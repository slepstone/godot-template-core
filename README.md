# Bootstrap Core

Shared runtime bootstrap infrastructure for games Instantiated from [godot-game-template](https://github.com/slepstone/godot-game-template): Settings, Persistence, Active Controller, Scene Change, Bundles mount, and infra-required presentation types.

Consumed as a git submodule at `addons/bootstrap_core`, pinned to a release tag (Bootstrap Core Pin). Scene Change, Settings, and Persistence autoload composition scenes are owned by the Game Project (not this repo).

## Develop / test

```bash
./tools/run_tests.sh
```

Requires Godot matching `.godot-version`. The script builds a temporary project that mounts this repo at `addons/bootstrap_core`.

## Release

```bash
git tag v0.1.0
git push origin v0.1.0
```

Game Projects and the Template Repository bump their submodule to the new tag.
