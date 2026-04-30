# Godot MCP

Godot MCP is a local Godot 4 editor automation bridge. It pairs a Godot
`EditorPlugin` with a small Python WebSocket bridge so external tools can inspect
and modify an open Godot project.

The addon is intentionally local-first: the bridge binds to `127.0.0.1` by
default, and the Godot editor connects out to it.

## Security Model

The registered tools can edit scenes, resources, scripts, and project files.
Run the bridge only on trusted machines, keep it bound to localhost unless you
know exactly what you are exposing, and connect only trusted controller clients.

## What It Can Do

- Inspect editor status and the active scene tree.
- Create, open, and save scenes.
- Create, delete, find, and edit nodes.
- Attach scripts and create simple GDScript templates.
- Create, load, edit, and save resources.
- Run and stop scenes from the editor.
- Build quick CSG greybox blockouts with boxes, cutouts, platforms, ramps, and stairs.
- Capture editor viewport screenshots.

See [docs/tool-reference.md](docs/tool-reference.md) for the current tool list.

## Requirements

- Godot 4.x. This repository is currently tested with Godot `4.6.1-stable`.
- Python 3.11 or newer.
- Windows or Linux. The bridge and addon are cross-platform; CI runs the Python
  package and addon packaging checks on both `windows-latest` and `ubuntu-latest`.

## Install The Godot Addon

For another Godot project, copy this directory into your project:

```text
addons/godot_mcp
```

Then enable `Godot MCP` in `Project > Project Settings > Plugins`.

The plugin connects to `ws://127.0.0.1:8765` by default. To change it, edit the
project setting:

```text
godot_mcp/bridge_url
```

This repository is also a minimal Godot project, so you can open the repo root
directly in the Godot editor to test the addon.

## Install The Python Bridge

From the repository root:

```powershell
python -m pip install -e .
```

Start the bridge:

```powershell
godot-mcp serve
```

Open Godot with the addon enabled. The plugin dock should show a connected
status once it reaches the bridge.

List registered tools:

```powershell
godot-mcp list-tools
```

Call a tool:

```powershell
godot-mcp call system.ping
godot-mcp call scene.get_tree
godot-mcp call greybox.add_platform --args '{"size":[6,1,4],"position":[0,0,0]}'
```

## Development Helpers

On Windows, the helper scripts can bootstrap and run a pinned Godot build:

```powershell
.\scripts\bootstrap-godot.ps1
.\scripts\run-godot.ps1
```

The pinned editor is installed under `tools/godot/`, which is ignored by Git.
On Linux, install Godot normally or use your distro/package-manager workflow,
then open this repository root as a Godot project.

Build a distributable addon zip:

```bash
python scripts/package_addon.py
```

The zip is written to `dist/godot_mcp_addon.zip`.

## Repository Layout

- `addons/godot_mcp/`: Godot editor plugin.
- `godot_mcp/`: Python bridge package and CLI.
- `scenes/mcp_sandbox.tscn`: Minimal scene for testing the addon in this repo.
- `scripts/`: Development and packaging helpers.
- `docs/`: Tool and protocol documentation.

## Publishing Note

Choose and add a license before publishing publicly. Without an explicit license,
outside users do not have clear reuse rights.
