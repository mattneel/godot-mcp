# Tool Reference

These tools are registered by the Godot addon when it connects to the local
bridge. Tool arguments are JSON objects.

## Editor And Project

- `system.ping`: Return bridge and editor version information.
- `editor.get_status`: Describe the active Godot editor session and current scene context.
- `editor.open_script`: Open a script file in the editor's script view.
- `project.run`: Run the current scene, main scene, or a specific scene from the editor.
- `project.stop`: Stop the currently playing scene.
- `debug.get_selected_node`: Return the current editor selection from the scene tree.

## Scenes

- `scene.create`: Create a scene file with a root node, save it to disk, and open it in the editor.
- `scene.get_tree`: Return the edited scene tree as a serializable hierarchy.
- `scene.open`: Open an existing scene file in the editor.
- `scene.save`: Save the active scene, optionally to a new path.

## Nodes

- `node.create`: Create a node under a parent in the active scene and optionally apply properties.
- `node.delete`: Delete a node from the active scene.
- `node.find`: Find nodes in the active scene by name, type, or script path.
- `node.get_properties`: Read properties from a node in the active scene.
- `node.set_properties`: Apply a property dictionary to an existing node in the active scene.
- `node.attach_script`: Attach a script file to a node in the active scene.
- `node.set_resource_property`: Assign a resource to a node property by loading it or creating it inline.

## Resources And Scripts

- `resource.create`: Create a resource, optionally apply properties, and optionally save it to disk.
- `resource.load`: Load a resource from disk and return its serialized properties.
- `resource.save`: Load a resource from disk, apply optional properties, and save it back.
- `script.create_from_template`: Create a GDScript file from a simple template and optionally open it in the editor.
- `script.attach_to_node`: Attach an existing script file to a node in the active scene.
- `script.reload_project`: Reload one script or every GDScript file in the project.

## Greyboxing

- `greybox.ensure_root`: Ensure a `CSGCombiner3D` root exists for additive/subtractive greyboxing.
- `greybox.add_box`: Create an additive `CSGBox3D` under the greybox root for blockouts.
- `greybox.subtract_box`: Create a subtractive `CSGBox3D` under the greybox root for carve-outs.
- `greybox.add_platform`: Create an additive platform box using width/depth/thickness inputs.
- `greybox.add_ramp`: Create an additive ramp wedge for quick traversal blockouts.
- `greybox.add_stairs`: Create additive CSG stairs for fast blockouts.
- `greybox.clear`: Clear greybox CSG children and optionally delete the greybox root.

## Viewport

- `viewport.capture_screenshot`: Capture an editor viewport screenshot to a PNG file inside the project.
