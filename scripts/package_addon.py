from __future__ import annotations

import argparse
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


def main() -> int:
    parser = argparse.ArgumentParser(description="Package the Godot MCP addon as a zip.")
    parser.add_argument(
        "--output",
        default="dist/godot_mcp_addon.zip",
        help="Output zip path, relative to the repository root unless absolute.",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    addon_root = repo_root / "addons" / "godot_mcp"
    plugin_cfg = addon_root / "plugin.cfg"
    if not plugin_cfg.exists():
        raise SystemExit(f"Could not find addon at '{addon_root}'.")

    output_path = Path(args.output)
    if not output_path.is_absolute():
        output_path = repo_root / output_path

    output_path.parent.mkdir(parents=True, exist_ok=True)
    if output_path.exists():
        output_path.unlink()

    with ZipFile(output_path, "w", compression=ZIP_DEFLATED) as archive:
        for path in sorted(addon_root.rglob("*")):
            if not path.is_file():
                continue
            archive.write(path, path.relative_to(repo_root).as_posix())

    print(output_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
