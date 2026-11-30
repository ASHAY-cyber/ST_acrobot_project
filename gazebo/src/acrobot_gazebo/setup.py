from glob import glob

from setuptools import find_packages, setup

package_name = "acrobot_gazebo"

setup(
    name=package_name,
    version="0.1.0",
    packages=find_packages(exclude=["test"]),
    data_files=[
        ("share/ament_index/resource_index/packages", ["resource/" + package_name]),
        ("share/" + package_name, ["package.xml"]),
        ("share/" + package_name + "/launch", glob("launch/*.launch.py")),
        ("share/" + package_name + "/config", glob("config/*.yaml")),
        ("share/" + package_name + "/worlds", glob("worlds/*.sdf")),
        ("lib/" + package_name, glob("scripts/*.sh")),
    ],
    install_requires=["setuptools"],
    zip_safe=True,
    maintainer="Ashay Tiwari",
    maintainer_email="todo@example.com",
    description="Acrobot simulation in Gazebo (gz sim) with the Phase 4 swing-up and LQR controller",
    license="MIT",
    entry_points={
        "console_scripts": [
            "acrobot_controller = acrobot_gazebo.controller_node:main",
            "acrobot_recorder = acrobot_gazebo.recorder_node:main",
            "acrobot_report = acrobot_gazebo.report:main",
            "acrobot_world_builder = acrobot_gazebo.world_builder:main",
        ],
    },
)
