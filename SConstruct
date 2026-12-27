#!/usr/bin/env python
# Builds the GAVS GDExtension (GAVSVosk) into addons/gavs/bin/<platform>/.
# Requires godot-cpp in thirdparty/godot-cpp (tag godot-4.5-stable).
#   scons                      -> debug build (editor + debug exports)
#   scons target=template_release
import os

env = SConscript("thirdparty/godot-cpp/SConstruct")
env.Append(CPPPATH=["src/"])
sources = Glob("src/*.cpp")

platform = env["platform"]
out_dir = "addons/gavs/bin/{}/".format(platform)
name = "libgavs{}{}".format(env["suffix"], env["SHLIBSUFFIX"])
library = env.SharedLibrary(out_dir + name, source=sources)
Default(library)
