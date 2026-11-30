"""Records the Gazebo recording camera to an H.264 .mp4, in sim time.

Frames come from the camera sensor in the world at a fixed sim-time rate, so
the video plays at real speed even if Gazebo ran slower than real time. A
dropped frame is filled with the previous one. The scenario title and the
controller's status line are drawn on each frame.

  sub  /acrobot/camera   sensor_msgs/Image (bridged from gz)
  sub  /acrobot/status   std_msgs/String   (controller status line)

Stops when the sim time reaches `duration` and exits (the launch file then
shuts everything down).
"""

import os
import shutil
import subprocess

import numpy as np
import rclpy
from rclpy.node import Node
from rclpy.qos import QoSProfile, ReliabilityPolicy
from rosgraph_msgs.msg import Clock
from sensor_msgs.msg import Image
from std_msgs.msg import String

try:
    import cv2
except ImportError:      # overlay is optional
    cv2 = None


class Recorder(Node):
    def __init__(self):
        super().__init__("acrobot_recorder")
        self.path = self.declare_parameter("output", "video.mp4").value
        self.fps = float(self.declare_parameter("fps", 30.0).value)
        self.duration = float(self.declare_parameter("duration", 20.0).value)
        self.title = self.declare_parameter("title", "").value
        os.makedirs(os.path.dirname(os.path.abspath(self.path)), exist_ok=True)
        self.proc = None
        self.size = None
        self.last = None
        self.n_written = 0
        self.status = ""
        self.finished = False
        qos = QoSProfile(depth=60, reliability=ReliabilityPolicy.RELIABLE)
        self.create_subscription(Image, "/acrobot/camera", self.on_image, qos)
        self.create_subscription(String, "/acrobot/status", self.on_status, 10)
        self.create_subscription(Clock, "/clock", self.on_clock, 10)
        self.get_logger().info(f"recording {self.duration:g} s of sim time to {self.path}")

    def on_clock(self, msg):
        # safety net: stop even if camera frames stopped arriving
        if msg.clock.sec + 1e-9 * msg.clock.nanosec > self.duration + 3.0 and not self.finished:
            self.get_logger().warn("sim time passed the end without the last camera frame; closing")
            self.close()

    def on_status(self, msg):
        self.status = msg.data

    def _open(self, w, h):
        if shutil.which("ffmpeg") is None:
            raise RuntimeError("ffmpeg not found")
        enc = subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True).stdout
        codec = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "20"] if "libx264" in enc \
            else ["-c:v", "mpeg4", "-q:v", "3"]
        cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
               "-s", f"{w}x{h}", "-r", f"{self.fps:g}", "-i", "-", *codec,
               "-pix_fmt", "yuv420p", "-movflags", "+faststart", self.path]
        self.proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
        self.size = (w, h)

    def _overlay(self, img):
        if cv2 is None:
            return img
        img = np.array(img, copy=True)          # ROS image buffers are read-only
        for i, (text, scale) in enumerate([(self.title, 0.7), (self.status, 0.55)]):
            if not text:
                continue
            y = 30 + 28 * i
            cv2.putText(img, text, (14, y), cv2.FONT_HERSHEY_SIMPLEX, scale, (255, 255, 255), 4, cv2.LINE_AA)
            cv2.putText(img, text, (14, y), cv2.FONT_HERSHEY_SIMPLEX, scale, (20, 20, 20), 1, cv2.LINE_AA)
        return img

    def on_image(self, msg):
        if self.finished:
            return
        t = msg.header.stamp.sec + 1e-9 * msg.header.stamp.nanosec
        if msg.encoding not in ("rgb8", "bgr8"):
            self.get_logger().warn(f"unsupported image encoding {msg.encoding}")
            return
        img = np.frombuffer(msg.data, dtype=np.uint8).reshape(msg.height, msg.step)[:, :msg.width * 3]
        img = img.reshape(msg.height, msg.width, 3)
        if msg.encoding == "bgr8":
            img = img[:, :, ::-1]
        if self.proc is None:
            self._open(msg.width, msg.height)
        frame = self._overlay(img).tobytes()

        target = int(round(t * self.fps))          # frame index this image belongs to
        while self.n_written < target and self.last is not None:
            self.proc.stdin.write(self.last)       # fill dropped frames
            self.n_written += 1
        if self.n_written <= target:
            self.proc.stdin.write(frame)
            self.n_written += 1
        self.last = frame
        if t >= self.duration:
            self.close()

    def close(self):
        if self.finished:
            return
        self.finished = True
        if self.proc is not None:
            self.proc.stdin.close()
            self.proc.wait()
            self.get_logger().info(f"saved {self.path} ({self.n_written} frames, "
                                   f"{self.n_written / self.fps:.1f} s)")
        else:
            self.get_logger().error("no camera images received: nothing recorded")


def main(args=None):
    rclpy.init(args=args)
    node = Recorder()
    try:
        while rclpy.ok() and not node.finished:
            rclpy.spin_once(node, timeout_sec=0.1)
    except KeyboardInterrupt:
        pass
    finally:
        node.close()
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
