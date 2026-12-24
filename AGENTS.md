# DriveTech

Two BeamNG.drive mods: DriveTech (`mod/`, driving electronics for every car and BMW setups for the ETK 800) and
DriveTech Bus (`mod_bus/`, Iveco drivetrains and ESP for the Wentward buses). Neither may depend on the other. Lua,
jbeam, small JavaScript UI apps, and Python tools. Everything is in English. The README describes the features and has the
file map under *Development*.

## Commands

```bash
pip install lupa
python tests/run_tests.py          # scenario tests for both mods against a mocked game
python tools/build.py              # validates every jbeam, pc and json file and builds the zips in dist/
python tools/gen_etk.py --report   # after changing F31 ECUs or configurations
python tools/gen_bus.py            # after changing bus parts
```

Run the tests and the build before a PR; CI runs the same two. `build.py --install` replaces the mods in the local game
folder, so only use it when asked. None of this starts the game: say what still has to be checked in BeamNG.

## Rules that are easy to break

- **Do not edit generated files.** `tools/gen_etk.py` writes `driveTech_etk_f31_ecus.jbeam` and most
  `etk800/drivetech_*.pc` files, `tools/gen_bus.py` writes `driveTechBus*_parts.jbeam`. Change the generator and run it;
  the build fails when the output is out of date.
- **LuaJIT 2.1, not a newer Lua.** On Macs with Apple silicon the tests fall back to Lua 5.1, so LuaJIT-only code can
  only be tested in CI there.
- **Leave AI and traffic cars alone.** Features run only while a player sits in the car, and leaving it resets
  everything.
- **Check for the hardware first.** A feature stays off when the car lacks the part it needs.
- **Never overwrite stock files.** Add new parts and files with a DriveTech name.
- **One failing feature must not stop the others.** Keep the isolation in `extensions/auto/driveTech.lua`, and undo a
  feature's changes when it is switched off.
- **Very light nodes on stiff beams explode on spawn.** The game integrates at 2000 Hz; the ballast nodes for standing
  passengers need about 10 kg each.
- **Real vehicle data needs a source.** Add it to the source list in the README, and label assumptions as such.
- New behaviour gets a scenario in `tests/test_drivetech.lua` or `tests/test_bus_esp.lua`. New settings go into
  `config.lua` and the options table in the README.

## Releases

`dist/` is not in the repository. A release is a `v*` tag on GitHub with `DriveTech.zip` and `DriveTech_Bus.zip`
attached by hand; no workflow publishes anything.
