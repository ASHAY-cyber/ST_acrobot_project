"""Run one acrobot scenario in Gazebo, with logging and (by default) a video.

    ros2 launch acrobot_gazebo acrobot.launch.py                          # p4_swingup
    ros2 launch acrobot_gazebo acrobot.launch.py scenario:=p3_0pi
    ros2 launch acrobot_gazebo acrobot.launch.py scenario:=push_test record:=false

Scenarios are defined in config/scenarios.yaml. Results go to
<out_dir>/<scenario>/: video.mp4, log.csv, summary.yaml, plot.png.
Everything shuts down by itself when the scenario's duration is reached.
"""

import os
import tempfile

from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import (DeclareLaunchArgument, EmitEvent, IncludeLaunchDescription,
                            OpaqueFunction, RegisterEventHandler)
from launch.event_handlers import OnProcessExit
from launch.events import Shutdown
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node

from acrobot_gazebo.experiment import load_config
from acrobot_gazebo.world_builder import build_world


def _truthy(s):
    return s.lower() in ("1", "true", "yes", "on")


def _setup(context):
    pkg = get_package_share_directory("acrobot_gazebo")
    arg = lambda n: LaunchConfiguration(n).perform(context)
    cfg_path, scen_path, name = arg("config"), arg("scenarios"), arg("scenario")
    record, headless = _truthy(arg("record")), _truthy(arg("headless"))
    out_dir = os.path.abspath(arg("out_dir"))

    cfg, scen = load_config(cfg_path, scen_path, name)
    duration = float(scen.get("duration", 20))
    world_path = os.path.join(tempfile.gettempdir(), f"acrobot_{name}.sdf")
    with open(world_path, "w") as fh:
        fh.write(build_world(cfg, start=scen["start"], camera=record))

    gazebo = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(
            os.path.join(get_package_share_directory("ros_gz_sim"), "launch", "gz_sim.launch.py")),
        launch_arguments={"gz_args": f"-r {'-s ' if headless else ''}{world_path}",
                          "on_exit_shutdown": "true"}.items(),
    )
    bridge = Node(
        package="ros_gz_bridge", executable="parameter_bridge", name="acrobot_bridge",
        parameters=[{"config_file": os.path.join(pkg, "config", "bridge.yaml"), "use_sim_time": True}],
        output="screen",
    )
    controller = Node(
        package="acrobot_gazebo", executable="acrobot_controller", name="acrobot_controller",
        parameters=[{"config_file": cfg_path, "scenarios_file": scen_path, "scenario": name,
                     "out_dir": out_dir, "keep_running": _truthy(arg("keep_running")),
                     "use_sim_time": True}],
        output="screen",
    )
    actions = [gazebo, bridge, controller]
    if record:
        recorder = Node(
            package="acrobot_gazebo", executable="acrobot_recorder", name="acrobot_recorder",
            parameters=[{"output": os.path.join(out_dir, name, "video.mp4"), "duration": duration,
                         "title": scen.get("title", name), "fps": 30.0, "use_sim_time": True}],
            output="screen",
        )
        actions.append(recorder)
        waiting = [controller, recorder]
    else:
        waiting = [controller]
    if not _truthy(arg("keep_running")):
        # shut down only after the controller has saved its results AND the
        # recorder has finished the video
        left = {"n": len(waiting)}

        def _one_done(event, ctx):
            left["n"] -= 1
            if left["n"] == 0:
                return [EmitEvent(event=Shutdown(reason="scenario finished"))]
            return []

        for proc in waiting:
            actions.append(RegisterEventHandler(OnProcessExit(target_action=proc, on_exit=_one_done)))
    return actions


def generate_launch_description():
    share = get_package_share_directory("acrobot_gazebo")
    return LaunchDescription([
        DeclareLaunchArgument("scenario", default_value="p4_swingup",
                              description="name from config/scenarios.yaml"),
        DeclareLaunchArgument("record", default_value="true", description="save video.mp4"),
        DeclareLaunchArgument("headless", default_value="false", description="no Gazebo GUI"),
        DeclareLaunchArgument("keep_running", default_value="false",
                              description="keep simulating after the scenario's duration"),
        DeclareLaunchArgument("out_dir", default_value=os.path.join(os.getcwd(), "results")),
        DeclareLaunchArgument("config", default_value=os.path.join(share, "config", "acrobot.yaml")),
        DeclareLaunchArgument("scenarios", default_value=os.path.join(share, "config", "scenarios.yaml")),
        OpaqueFunction(function=_setup),
    ])
