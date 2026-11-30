"""ROS 2 node: runs one scenario (config/scenarios.yaml) on the Gazebo acrobot.

  sub  /joint_states            sensor_msgs/JointState  (from Gazebo)
  pub  /acrobot/elbow_torque    std_msgs/Float64        (to Gazebo)
  push test: an EntityWrench straight to Gazebo (/world/acrobot_world/wrench), a torque on
             link 1 for one physics step = a shoulder impulse. Sent with gz-transport's Python
             bindings if installed, otherwise with the `gz topic` command.
  pub  /acrobot/energy          std_msgs/Float64        E, J
  pub  /acrobot/lyapunov        std_msgs/Float64        V = e'Se for the active LQR
  pub  /acrobot/mode            std_msgs/String         kick | pumping | lqr | PUSH | off
  pub  /acrobot/status          std_msgs/String         one-line status (video overlay)

When the scenario's duration is reached it writes log.csv, summary.yaml and
plot.png to <out_dir>/<scenario>/, then (unless keep_running) exits.
"""

import os

import numpy as np
import rclpy
from rclpy.node import Node
from sensor_msgs.msg import JointState
from std_msgs.msg import Float64, String
import shutil
import subprocess

WRENCH_TOPIC = "/world/acrobot_world/wrench"

from acrobot_gazebo.experiment import Experiment, load_config


class ScenarioController(Node):
    def __init__(self):
        super().__init__("acrobot_controller")
        cfg_path = self.declare_parameter("config_file", "").value
        scen_path = self.declare_parameter("scenarios_file", "").value
        name = self.declare_parameter("scenario", "p4_swingup").value
        self.out_dir = os.path.join(self.declare_parameter("out_dir", "results").value, name)
        self.keep_running = bool(self.declare_parameter("keep_running", False).value)

        try:  # load matplotlib now, so the plot at the end is quick
            import matplotlib
            matplotlib.use("Agg")
            import matplotlib.pyplot  # noqa: F401
        except Exception as exc:
            self.get_logger().warn(f"matplotlib unavailable, no plot.png: {exc}")
        cfg, scen = load_config(cfg_path, scen_path, name)
        self.ex = Experiment(cfg, scen)
        self.start = scen["start"]          # Gazebo reports angles relative to this pose
        self.title = scen.get("title", name)
        c = self.ex.ctrl
        self.get_logger().info(f"scenario {name}: {self.title}")
        self.get_logger().info(f"controller {c.kind}, equilibrium ({c.xs[0]:.3f}, {c.xs[1]:.3f}), "
                               f"start ({self.start[0]:.3f}, {self.start[1]:.3f}), {self.ex.duration:g} s")
        self.get_logger().info(f"K = {np.round(c.K, 1).tolist()}")

        self.pub_tau = self.create_publisher(Float64, "/acrobot/elbow_torque", 10)
        self.step = float(cfg.get("simulation", {}).get("physics_step", 0.001))
        self.send_push = None
        if self.ex.pushes:
            self.send_push, how = self._make_pusher()
            self.get_logger().info(f"pushes go to Gazebo via {how}")
        self.pub_E = self.create_publisher(Float64, "/acrobot/energy", 10)
        self.pub_V = self.create_publisher(Float64, "/acrobot/lyapunov", 10)
        self.pub_mode = self.create_publisher(String, "/acrobot/mode", 10)
        self.pub_status = self.create_publisher(String, "/acrobot/status", 10)
        self.create_subscription(JointState, "/joint_states", self.on_state, 10)
        self.last_mode = None
        self.saved = False
        self.logged_pushes = set()
        self.finished = False

    def _make_pusher(self):
        """A function J -> applies torque J/step about x on link 1 for one physics step."""
        step = self.step
        try:
            from gz.transport13 import Node as GzNode
            from gz.msgs10.entity_pb2 import Entity
            from gz.msgs10.entity_wrench_pb2 import EntityWrench
            self._gz_node = GzNode()
            pub = self._gz_node.advertise(WRENCH_TOPIC, EntityWrench)

            def send(J):
                m = EntityWrench()
                m.entity.name = "acrobot::link1"
                m.entity.type = Entity.LINK
                m.wrench.torque.x = float(J) / step
                pub.publish(m)
            return send, "gz-transport (Python)"
        except Exception as exc:
            if shutil.which("gz") is None:
                raise RuntimeError(f"no way to send pushes to Gazebo ({exc})")

            def send(J):
                req = (f"entity: {{name: 'acrobot::link1', type: LINK}}, "
                       f"wrench: {{torque: {{x: {float(J) / step}}}}}")
                subprocess.Popen(["gz", "topic", "-t", WRENCH_TOPIC, "-m", "gz.msgs.EntityWrench",
                                  "-p", req], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return send, "the gz topic command"

    def on_state(self, msg):
        try:
            i1, i2 = msg.name.index("shoulder"), msg.name.index("elbow")
        except ValueError:
            return
        if len(msg.velocity) <= max(i1, i2):
            return
        x = np.array([msg.position[i1] + self.start[0], msg.position[i2] + self.start[1],
                      msg.velocity[i1], msg.velocity[i2]])
        t_abs = msg.header.stamp.sec + 1e-9 * msg.header.stamp.nanosec

        tau, push, mode, t, V, E = self.ex.step(t_abs, x)
        self.pub_tau.publish(Float64(data=float(tau)))
        if push:
            self.send_push(push)
        self.pub_E.publish(Float64(data=float(E)))
        self.pub_V.publish(Float64(data=float(V)))
        self.pub_mode.publish(String(data=mode))
        line = f"t = {t:5.2f} s   mode: {mode:7s}   elbow torque {tau:+6.1f} N m   V = {V:.3g}"
        if push or (self.ex.pending and t - self.ex.pending["t"] < 1.0):
            line += f"   PUSH {self.ex.pending['impulse']:g} N m s"
        self.pub_status.publish(String(data=line))

        if mode != self.last_mode and mode != "PUSH":
            self.get_logger().info(f"t = {t:6.2f} s: {mode}  (E = {E:.2f} J, V = {V:.3g})")
            self.last_mode = mode
        if self.ex.pending is not None and self.ex.pending["t"] not in self.logged_pushes:
            self.logged_pushes.add(self.ex.pending["t"])
            self.get_logger().info(f"t = {t:6.2f} s: push {self.ex.pending['impulse']:g} N m s")

        if self.ex.done and not self.saved:
            self.saved = True
            s = self.ex.save(self.out_dir)
            self.get_logger().info("RESULT " + ("PASS" if s["PASS"] else "FAIL") + f": {s}")
            if "plot_error" in s:
                self.get_logger().error(f"plot failed: {s['plot_error']}")
            self.get_logger().info(f"saved results in {self.out_dir}")
            if not self.keep_running:
                self.finished = True


def main(args=None):
    rclpy.init(args=args)
    node = ScenarioController()
    try:
        while rclpy.ok() and not node.finished:
            rclpy.spin_once(node, timeout_sec=0.1)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
