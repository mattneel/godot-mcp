# Development

## Platform Support

The Python bridge and Godot addon are intended to be cross-platform. CI verifies
the Python package and addon packaging on Windows and Ubuntu.

Godot editor smoke tests still need per-platform runners with a Godot binary
available. The Windows helper below is only a convenience script for local
development.

## Bootstrapping Godot On Windows

The helper scripts are optional. They download a pinned Godot editor build into
ignored local tooling directories.

```powershell
.\scripts\bootstrap-godot.ps1
.\scripts\run-godot.ps1
```

Defaults:

- Godot version: `4.6.1-stable`
- Download cache: `tools/downloads/`
- Editor install: `tools/godot/4.6.1-stable/`
- Project path: repository root

Use another project path:

```powershell
.\scripts\run-godot.ps1 -ProjectPath .\examples\my_project
```

Pass normal Godot arguments after the script options:

```powershell
.\scripts\run-godot.ps1 --editor --path .
```

## Local Bridge Loop

Start the Python bridge:

```powershell
godot-mcp serve
```

Open the Godot editor and enable the addon. The plugin registers its tools every
time it connects, so code changes to the GDScript command registry can be
reloaded by reconnecting the plugin.

## Packaging

Create an addon zip suitable for attaching to a release:

```bash
python scripts/package_addon.py
```

The package contains only:

```text
addons/godot_mcp
```
