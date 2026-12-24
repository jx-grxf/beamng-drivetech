"""Runs the DriveTech Lua tests inside LuaJIT 2.1 (the Lua version BeamNG uses).

    pip install lupa
    python tests/run_tests.py

The lupa wheels for Macs with Apple silicon contain no LuaJIT. The tests run in Lua 5.1 there,
which has the same syntax and standard library apart from the LuaJIT extensions.
"""
import os
import sys

try:
    from lupa import luajit21 as lua_runtime
except ImportError:
    from lupa import lua51 as lua_runtime

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
mod_root = os.path.join(root, "mod").replace("\\", "/")
tests_dir = os.path.join(root, "tests").replace("\\", "/")

lua = lua_runtime.LuaRuntime(unpack_returned_tuples=True)
print("Lua runtime:", lua_runtime.__name__)
lua.execute(f'package.path = "{mod_root}/lua/vehicle/?.lua;{tests_dir}/?.lua;" .. package.path')
lua.globals().MOD_ROOT = mod_root
failed = lua.execute(f'return dofile("{tests_dir}/test_drivetech.lua")')

# DriveTech Bus ESP lives in its own mod tree
lua.globals().MOD_BUS_ROOT = os.path.join(root, "mod_bus").replace("\\", "/")
print("\n--- DriveTech Bus ESP ---")
failed_bus = lua.execute(f'return dofile("{tests_dir}/test_bus_esp.lua")')
sys.exit(1 if (failed or failed_bus) else 0)
