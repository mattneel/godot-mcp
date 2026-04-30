@tool
extends RefCounted

var _plugin: EditorPlugin
var _commands := {}


func _init(plugin: EditorPlugin) -> void:
    _plugin = plugin
    _register_builtin_commands()


func register_command(name: String, description: String, callback: Callable, input_schema = {}) -> void:
    _commands[name] = {
        "name": name,
        "description": description,
        "callback": callback,
        "input_schema": input_schema,
    }


func describe_commands() -> Array[Dictionary]:
    var tool_names: Array = _commands.keys()
    tool_names.sort()

    var tools: Array[Dictionary] = []
    for tool_name_variant in tool_names:
        var tool_name := String(tool_name_variant)
        var definition: Dictionary = _commands[tool_name]
        tools.append({
            "name": definition["name"],
            "description": definition["description"],
            "input_schema": definition["input_schema"],
        })
    return tools


func command_count() -> int:
    return _commands.size()


func execute_command(name: String, arguments: Dictionary) -> Dictionary:
    if not _commands.has(name):
        return {
            "ok": false,
            "error": "Unknown tool '%s'." % name,
        }

    var definition: Dictionary = _commands[name]
    var callback: Callable = definition["callback"]
    var result = callback.call(arguments)
    if typeof(result) == TYPE_DICTIONARY and result.has("ok"):
        return result

    return {
        "ok": true,
        "result": result,
    }


func _register_builtin_commands() -> void:
    register_command(
        "editor.get_status",
        "Describe the active Godot editor session and current scene context.",
        Callable(self, "_cmd_editor_get_status"),
        {}
    )
    register_command(
        "scene.create",
        "Create a scene file with a root node, save it to disk, and open it in the editor.",
        Callable(self, "_cmd_scene_create"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "root_type": {"type": "string"},
                "name": {"type": "string"},
                "open": {"type": "boolean"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "scene.get_tree",
        "Return the edited scene tree as a serializable hierarchy.",
        Callable(self, "_cmd_scene_get_tree"),
        {}
    )
    register_command(
        "scene.open",
        "Open an existing scene file in the editor.",
        Callable(self, "_cmd_scene_open"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "scene.save",
        "Save the active scene, optionally to a new path.",
        Callable(self, "_cmd_scene_save"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
            },
        }
    )
    register_command(
        "node.create",
        "Create a node under a parent in the active scene and optionally apply properties.",
        Callable(self, "_cmd_node_create"),
        {
            "type": "object",
            "properties": {
                "type": {"type": "string"},
                "name": {"type": "string"},
                "parent_path": {"type": "string"},
                "properties": {"type": "object"},
            },
            "required": ["type"],
        }
    )
    register_command(
        "node.delete",
        "Delete a node from the active scene.",
        Callable(self, "_cmd_node_delete"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
            },
            "required": ["node_path"],
        }
    )
    register_command(
        "node.find",
        "Find nodes in the active scene by name, type, or script path.",
        Callable(self, "_cmd_node_find"),
        {
            "type": "object",
            "properties": {
                "parent_path": {"type": "string"},
                "name_contains": {"type": "string"},
                "exact_name": {"type": "string"},
                "type": {"type": "string"},
                "script_path": {"type": "string"},
                "max_results": {"type": "integer"},
            },
        }
    )
    register_command(
        "node.get_properties",
        "Read properties from a node in the active scene.",
        Callable(self, "_cmd_node_get_properties"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
                "properties": {
                    "type": "array",
                    "items": {"type": "string"},
                },
                "storage_only": {"type": "boolean"},
            },
            "required": ["node_path"],
        }
    )
    register_command(
        "node.attach_script",
        "Attach a script file to a node in the active scene.",
        Callable(self, "_cmd_node_attach_script"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
                "script_path": {"type": "string"},
                "edit_script": {"type": "boolean"},
            },
            "required": ["node_path", "script_path"],
        }
    )
    register_command(
        "node.set_properties",
        "Apply a property dictionary to an existing node in the active scene.",
        Callable(self, "_cmd_node_set_properties"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
                "properties": {"type": "object"},
            },
            "required": ["node_path", "properties"],
        }
    )
    register_command(
        "node.set_resource_property",
        "Assign a resource to a node property, either by loading it or creating it inline.",
        Callable(self, "_cmd_node_set_resource_property"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
                "property_name": {"type": "string"},
                "resource_path": {"type": "string"},
                "resource_type": {"type": "string"},
                "resource_properties": {"type": "object"},
                "save_path": {"type": "string"},
            },
            "required": ["node_path", "property_name"],
        }
    )
    register_command(
        "resource.create",
        "Create a resource, optionally apply properties, and optionally save it to disk.",
        Callable(self, "_cmd_resource_create"),
        {
            "type": "object",
            "properties": {
                "type": {"type": "string"},
                "path": {"type": "string"},
                "properties": {"type": "object"},
                "edit": {"type": "boolean"},
            },
            "required": ["type"],
        }
    )
    register_command(
        "resource.load",
        "Load a resource from disk and return its serialized properties.",
        Callable(self, "_cmd_resource_load"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "properties": {
                    "type": "array",
                    "items": {"type": "string"},
                },
                "edit": {"type": "boolean"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "resource.save",
        "Load a resource from disk, apply optional properties, and save it back.",
        Callable(self, "_cmd_resource_save"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "properties": {"type": "object"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "system.ping",
        "Return bridge and editor version information.",
        Callable(self, "_cmd_system_ping"),
        {}
    )
    register_command(
        "script.create_from_template",
        "Create a GDScript file from a simple template and optionally open it in the editor.",
        Callable(self, "_cmd_script_create_from_template"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "base_type": {"type": "string"},
                "class_name": {"type": "string"},
                "tool": {"type": "boolean"},
                "body": {"type": "string"},
                "edit": {"type": "boolean"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "script.attach_to_node",
        "Attach an existing script file to a node in the active scene.",
        Callable(self, "_cmd_script_attach_to_node"),
        {
            "type": "object",
            "properties": {
                "node_path": {"type": "string"},
                "script_path": {"type": "string"},
                "edit_script": {"type": "boolean"},
            },
            "required": ["node_path", "script_path"],
        }
    )
    register_command(
        "script.reload_project",
        "Reload one script or every GDScript file in the project.",
        Callable(self, "_cmd_script_reload_project"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
            },
        }
    )
    register_command(
        "editor.open_script",
        "Open a script file in the editor's script view.",
        Callable(self, "_cmd_editor_open_script"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "line": {"type": "integer"},
                "column": {"type": "integer"},
                "focus": {"type": "boolean"},
            },
            "required": ["path"],
        }
    )
    register_command(
        "project.run",
        "Run the current scene, the main scene, or a specific scene from the editor.",
        Callable(self, "_cmd_project_run"),
        {
            "type": "object",
            "properties": {
                "mode": {"type": "string"},
                "path": {"type": "string"},
            },
        }
    )
    register_command(
        "project.stop",
        "Stop the currently playing scene.",
        Callable(self, "_cmd_project_stop"),
        {}
    )
    register_command(
        "debug.get_selected_node",
        "Return the current editor selection from the scene tree.",
        Callable(self, "_cmd_debug_get_selected_node"),
        {
            "type": "object",
            "properties": {
                "all": {"type": "boolean"},
            },
        }
    )
    register_command(
        "greybox.ensure_root",
        "Ensure a CSGCombiner3D root exists for additive/subtractive greyboxing.",
        Callable(self, "_cmd_greybox_ensure_root"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.add_box",
        "Create an additive CSGBox3D under the greybox root for blockouts.",
        Callable(self, "_cmd_greybox_add_box"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "name": {"type": "string"},
                "size": {"type": "object"},
                "position": {"type": "object"},
                "rotation_degrees": {"type": "object"},
                "scale": {"type": "object"},
                "color": {"type": "object"},
                "material_path": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.subtract_box",
        "Create a subtractive CSGBox3D under the greybox root for carve-outs.",
        Callable(self, "_cmd_greybox_subtract_box"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "name": {"type": "string"},
                "size": {"type": "object"},
                "position": {"type": "object"},
                "rotation_degrees": {"type": "object"},
                "scale": {"type": "object"},
                "color": {"type": "object"},
                "material_path": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.add_platform",
        "Create an additive platform box under the greybox root using width/depth/thickness inputs.",
        Callable(self, "_cmd_greybox_add_platform"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "name": {"type": "string"},
                "width": {"type": "number"},
                "depth": {"type": "number"},
                "thickness": {"type": "number"},
                "position": {"type": "object"},
                "rotation_degrees": {"type": "object"},
                "scale": {"type": "object"},
                "color": {"type": "object"},
                "material_path": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.add_ramp",
        "Create an additive ramp wedge under the greybox root for quick traversal blockouts.",
        Callable(self, "_cmd_greybox_add_ramp"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "name": {"type": "string"},
                "width": {"type": "number"},
                "height": {"type": "number"},
                "length": {"type": "number"},
                "direction": {"type": "string"},
                "position": {"type": "object"},
                "rotation_degrees": {"type": "object"},
                "scale": {"type": "object"},
                "color": {"type": "object"},
                "material_path": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.add_stairs",
        "Create additive CSG stairs under the greybox root for fast blockouts.",
        Callable(self, "_cmd_greybox_add_stairs"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "name": {"type": "string"},
                "step_count": {"type": "integer"},
                "step_width": {"type": "number"},
                "step_height": {"type": "number"},
                "step_depth": {"type": "number"},
                "direction": {"type": "string"},
                "position": {"type": "object"},
                "rotation_degrees": {"type": "object"},
                "scale": {"type": "object"},
                "color": {"type": "object"},
                "material_path": {"type": "string"},
                "use_collision": {"type": "boolean"},
                "collision_layer": {"type": "integer"},
                "collision_mask": {"type": "integer"},
                "collision_priority": {"type": "number"},
            },
        }
    )
    register_command(
        "greybox.clear",
        "Clear greybox CSG children and optionally delete the greybox root.",
        Callable(self, "_cmd_greybox_clear"),
        {
            "type": "object",
            "properties": {
                "greybox_path": {"type": "string"},
                "parent_path": {"type": "string"},
                "root_name": {"type": "string"},
                "delete_root": {"type": "boolean"},
            },
        }
    )
    register_command(
        "viewport.capture_screenshot",
        "Capture an editor viewport screenshot to a PNG file inside the project.",
        Callable(self, "_cmd_viewport_capture_screenshot"),
        {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "viewport": {"type": "string"},
                "viewport_index": {"type": "integer"},
            },
        }
    )


func _cmd_editor_get_status(_arguments: Dictionary) -> Dictionary:
    var editor_interface := _plugin.get_editor_interface()
    var edited_scene := editor_interface.get_edited_scene_root()
    return {
        "ok": true,
        "result": {
            "project_name": ProjectSettings.get_setting("application/config/name", ""),
            "plugin_version": "0.1.0",
            "engine_version": Engine.get_version_info(),
            "edited_scene_name": edited_scene.name if edited_scene != null else "",
            "edited_scene_path": edited_scene.scene_file_path if edited_scene != null else "",
            "is_playing_scene": editor_interface.is_playing_scene(),
            "playing_scene": editor_interface.get_playing_scene(),
            "selected_node_count": editor_interface.get_selection().get_selected_nodes().size(),
            "tool_count": command_count(),
        },
    }


func _cmd_scene_get_tree(_arguments: Dictionary) -> Dictionary:
    var root := _plugin.get_editor_interface().get_edited_scene_root()
    if root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    return {
        "ok": true,
        "result": _serialize_node(root),
    }


func _cmd_scene_create(arguments: Dictionary) -> Dictionary:
    var scene_path := _normalize_scene_path(String(arguments.get("path", "")))
    if scene_path.is_empty():
        return {
            "ok": false,
            "error": "scene.create requires a non-empty path.",
        }

    var root_type := String(arguments.get("root_type", "Node3D")).strip_edges()
    var root_name := String(arguments.get("name", "")).strip_edges()
    var should_open := bool(arguments.get("open", true))

    var root_result := _instantiate_node_type(root_type)
    if not bool(root_result.get("ok", false)):
        return root_result

    var root: Node = root_result["node"]
    if root_name.is_empty():
        root_name = scene_path.get_file().get_basename()
    root.name = root_name

    var ensure_error := _ensure_res_directory(scene_path)
    if ensure_error != OK:
        root.free()
        return {
            "ok": false,
            "error": "Could not create directory for %s (error %d)." % [scene_path, ensure_error],
        }

    var packed := PackedScene.new()
    var pack_error := packed.pack(root)
    if pack_error != OK:
        root.free()
        return {
            "ok": false,
            "error": "Could not pack new scene root (error %d)." % pack_error,
        }

    var save_error := ResourceSaver.save(packed, scene_path)
    root.free()
    if save_error != OK:
        return {
            "ok": false,
            "error": "Could not save scene to %s (error %d)." % [scene_path, save_error],
        }

    var editor_interface := _plugin.get_editor_interface()
    if should_open:
        editor_interface.open_scene_from_path(scene_path)
    editor_interface.select_file(scene_path)

    return {
        "ok": true,
        "result": {
            "path": scene_path,
            "root_name": root_name,
            "root_type": root_type,
            "opened": should_open,
        },
    }


func _cmd_scene_open(arguments: Dictionary) -> Dictionary:
    var scene_path := _normalize_scene_path(String(arguments.get("path", "")))
    if scene_path.is_empty():
        return {
            "ok": false,
            "error": "scene.open requires a non-empty path.",
        }
    if not ResourceLoader.exists(scene_path):
        return {
            "ok": false,
            "error": "Scene path does not exist: %s" % scene_path,
        }

    var editor_interface := _plugin.get_editor_interface()
    editor_interface.open_scene_from_path(scene_path)
    editor_interface.select_file(scene_path)
    return {
        "ok": true,
        "result": {
            "path": scene_path,
        },
    }


func _cmd_scene_save(arguments: Dictionary) -> Dictionary:
    var editor_interface := _plugin.get_editor_interface()
    var root := editor_interface.get_edited_scene_root()
    if root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var scene_path := _normalize_scene_path(String(arguments.get("path", "")))
    if scene_path.is_empty():
        var save_error := editor_interface.save_scene()
        if save_error != OK:
            return {
                "ok": false,
                "error": "EditorInterface.save_scene failed with error %d." % save_error,
            }
        return {
            "ok": true,
            "result": {
                "path": root.scene_file_path,
            },
        }

    var ensure_error := _ensure_res_directory(scene_path)
    if ensure_error != OK:
        return {
            "ok": false,
            "error": "Could not create directory for %s (error %d)." % [scene_path, ensure_error],
        }

    editor_interface.save_scene_as(scene_path, false)
    editor_interface.select_file(scene_path)
    return {
        "ok": true,
        "result": {
            "path": scene_path,
        },
    }


func _cmd_node_create(arguments: Dictionary) -> Dictionary:
    var type_name := String(arguments.get("type", "")).strip_edges()
    if type_name.is_empty():
        return {
            "ok": false,
            "error": "node.create requires a node type.",
        }

    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var parent_path := String(arguments.get("parent_path", "")).strip_edges()
    var parent_node := _resolve_node(scene_root, parent_path)
    if parent_node == null:
        return {
            "ok": false,
            "error": "Could not resolve parent node '%s'." % parent_path,
        }

    var node_result := _instantiate_node_type(type_name)
    if not bool(node_result.get("ok", false)):
        return node_result

    var new_node: Node = node_result["node"]
    var desired_name := String(arguments.get("name", "")).strip_edges()
    if desired_name.is_empty():
        desired_name = type_name
    new_node.name = desired_name
    parent_node.add_child(new_node)
    new_node.owner = parent_node.owner if parent_node.owner != null else scene_root

    var properties = arguments.get("properties", {})
    if typeof(properties) == TYPE_DICTIONARY and not properties.is_empty():
        var apply_result := _apply_properties(new_node, properties)
        if not bool(apply_result.get("ok", false)):
            new_node.free()
            return apply_result

    var editor_interface := _plugin.get_editor_interface()
    editor_interface.edit_node(new_node)
    _mark_scene_edited(scene_root)

    return {
        "ok": true,
        "result": {
            "node": _serialize_node(new_node),
            "scene_path": scene_root.scene_file_path,
        },
    }


func _cmd_node_set_properties(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var node_path := String(arguments.get("node_path", "")).strip_edges()
    if node_path.is_empty():
        return {
            "ok": false,
            "error": "node.set_properties requires a node_path.",
        }

    var properties = arguments.get("properties", {})
    if typeof(properties) != TYPE_DICTIONARY:
        return {
            "ok": false,
            "error": "node.set_properties requires a properties dictionary.",
        }

    var node := _resolve_node(scene_root, node_path)
    if node == null:
        return {
            "ok": false,
            "error": "Could not resolve node '%s'." % node_path,
        }

    var prepare_result := _prepare_properties(node, properties)
    if not bool(prepare_result.get("ok", false)):
        return prepare_result

    var prepared_values: Dictionary = prepare_result.get("values", {})
    var undo_redo := _plugin.get_undo_redo()
    undo_redo.create_action("Godot MCP Set Node Properties")
    for property_key_variant in prepared_values.keys():
        var property_key := String(property_key_variant)
        undo_redo.add_do_method(self, "_set_object_property", node, property_key, prepared_values[property_key_variant])
        undo_redo.add_undo_method(self, "_set_object_property", node, property_key, node.get(property_key))
    undo_redo.commit_action()

    _plugin.get_editor_interface().edit_node(node)
    _mark_scene_edited(scene_root)

    var applied := {}
    for property_key_variant in prepared_values.keys():
        var property_key := String(property_key_variant)
        applied[property_key] = _serialize_variant(node.get(property_key))

    return {
        "ok": true,
        "result": {
            "node": _serialize_node(node),
            "applied": applied,
        },
    }


func _cmd_node_delete(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var node_path := String(arguments.get("node_path", "")).strip_edges()
    var node := _resolve_node(scene_root, node_path)
    if node == null:
        return {
            "ok": false,
            "error": "Could not resolve node '%s'." % node_path,
        }
    if node == scene_root:
        return {
            "ok": false,
            "error": "Deleting the edited scene root is not supported.",
        }

    var serialized_node := _serialize_node(node)
    var parent := node.get_parent()
    var selection := _plugin.get_editor_interface().get_selection()
    selection.remove_node(node)
    if parent != null:
        parent.remove_child(node)
    node.queue_free()
    _mark_scene_edited(scene_root)

    return {
        "ok": true,
        "result": {
            "deleted": serialized_node,
        },
    }


func _cmd_node_find(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var parent_path := String(arguments.get("parent_path", "")).strip_edges()
    var search_root := _resolve_node(scene_root, parent_path)
    if search_root == null:
        return {
            "ok": false,
            "error": "Could not resolve parent node '%s'." % parent_path,
        }

    var max_results := int(arguments.get("max_results", 25))
    if max_results <= 0:
        max_results = 25

    var criteria := {
        "name_contains": String(arguments.get("name_contains", "")).strip_edges(),
        "exact_name": String(arguments.get("exact_name", "")).strip_edges(),
        "type": String(arguments.get("type", "")).strip_edges(),
        "script_path": _normalize_resource_path(String(arguments.get("script_path", ""))),
    }

    var results := []
    _search_nodes(search_root, criteria, results, max_results)
    return {
        "ok": true,
        "result": {
            "count": results.size(),
            "nodes": results,
        },
    }


func _cmd_node_get_properties(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var node_path := String(arguments.get("node_path", "")).strip_edges()
    var node := _resolve_node(scene_root, node_path)
    if node == null:
        return {
            "ok": false,
            "error": "Could not resolve node '%s'." % node_path,
        }

    return {
        "ok": true,
        "result": {
            "node": _serialize_node(node),
            "properties": _serialize_object_properties(
                node,
                arguments.get("properties", []),
                bool(arguments.get("storage_only", true))
            ),
        },
    }


func _cmd_node_attach_script(arguments: Dictionary) -> Dictionary:
    return _attach_script_to_node(
        String(arguments.get("node_path", "")),
        String(arguments.get("script_path", "")),
        bool(arguments.get("edit_script", false))
    )


func _cmd_node_set_resource_property(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var node_path := String(arguments.get("node_path", "")).strip_edges()
    var property_name := String(arguments.get("property_name", "")).strip_edges()
    if node_path.is_empty() or property_name.is_empty():
        return {
            "ok": false,
            "error": "node.set_resource_property requires node_path and property_name.",
        }

    var node := _resolve_node(scene_root, node_path)
    if node == null:
        return {
            "ok": false,
            "error": "Could not resolve node '%s'." % node_path,
        }
    if not _has_property(node, property_name):
        return {
            "ok": false,
            "error": "Property '%s' does not exist on %s." % [property_name, node.get_class()],
        }

    var resource: Resource = null
    var resource_path := _normalize_resource_path(String(arguments.get("resource_path", "")))
    if not resource_path.is_empty():
        resource = ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_REPLACE) as Resource
    else:
        var resource_type := String(arguments.get("resource_type", "")).strip_edges()
        if resource_type.is_empty():
            return {
                "ok": false,
                "error": "node.set_resource_property requires either resource_path or resource_type.",
            }
        var resource_result := _instantiate_resource_type(resource_type)
        if not bool(resource_result.get("ok", false)):
            return resource_result
        resource = resource_result["resource"]

    if resource == null:
        return {
            "ok": false,
            "error": "Could not load or instantiate the requested resource.",
        }

    var resource_properties = arguments.get("resource_properties", {})
    if typeof(resource_properties) == TYPE_DICTIONARY and not resource_properties.is_empty():
        var apply_result := _apply_properties(resource, resource_properties)
        if not bool(apply_result.get("ok", false)):
            return apply_result

    var save_path := _normalize_resource_path(String(arguments.get("save_path", "")), ".tres")
    if not save_path.is_empty():
        var ensure_error := _ensure_res_directory(save_path)
        if ensure_error != OK:
            return {
                "ok": false,
                "error": "Could not create directory for %s (error %d)." % [save_path, ensure_error],
            }
        var save_error := ResourceSaver.save(resource, save_path)
        if save_error != OK:
            return {
                "ok": false,
                "error": "Could not save resource to %s (error %d)." % [save_path, save_error],
            }
        resource_path = save_path

    node.set(property_name, resource)
    _mark_scene_edited(scene_root)
    return {
        "ok": true,
        "result": {
            "node": _serialize_node(node),
            "property_name": property_name,
            "resource": _serialize_resource(resource),
            "resource_path": resource_path,
        },
    }


func _cmd_resource_create(arguments: Dictionary) -> Dictionary:
    var type_name := String(arguments.get("type", "")).strip_edges()
    if type_name.is_empty():
        return {
            "ok": false,
            "error": "resource.create requires a resource type.",
        }

    var resource_result := _instantiate_resource_type(type_name)
    if not bool(resource_result.get("ok", false)):
        return resource_result

    var resource: Resource = resource_result["resource"]
    var properties = arguments.get("properties", {})
    if typeof(properties) == TYPE_DICTIONARY and not properties.is_empty():
        var apply_result := _apply_properties(resource, properties)
        if not bool(apply_result.get("ok", false)):
            return apply_result

    var resource_path := _normalize_resource_path(String(arguments.get("path", "")), ".tres")
    if not resource_path.is_empty():
        var ensure_error := _ensure_res_directory(resource_path)
        if ensure_error != OK:
            return {
                "ok": false,
                "error": "Could not create directory for %s (error %d)." % [resource_path, ensure_error],
            }
        var save_error := ResourceSaver.save(resource, resource_path)
        if save_error != OK:
            return {
                "ok": false,
                "error": "Could not save resource to %s (error %d)." % [resource_path, save_error],
            }
        resource = ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_REPLACE) as Resource

    if bool(arguments.get("edit", false)):
        _plugin.get_editor_interface().edit_resource(resource)

    return {
        "ok": true,
        "result": _serialize_resource(resource),
    }


func _cmd_resource_load(arguments: Dictionary) -> Dictionary:
    var resource_path := _normalize_resource_path(String(arguments.get("path", "")))
    if resource_path.is_empty():
        return {
            "ok": false,
            "error": "resource.load requires a path.",
        }

    var resource: Resource = ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_REPLACE) as Resource
    if resource == null:
        return {
            "ok": false,
            "error": "Could not load resource at %s." % resource_path,
        }

    if bool(arguments.get("edit", false)):
        _plugin.get_editor_interface().edit_resource(resource)

    return {
        "ok": true,
        "result": _serialize_resource(resource, arguments.get("properties", [])),
    }


func _cmd_resource_save(arguments: Dictionary) -> Dictionary:
    var resource_path := _normalize_resource_path(String(arguments.get("path", "")))
    if resource_path.is_empty():
        return {
            "ok": false,
            "error": "resource.save requires a path.",
        }

    var resource: Resource = ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_REPLACE) as Resource
    if resource == null:
        return {
            "ok": false,
            "error": "Could not load resource at %s." % resource_path,
        }

    var properties = arguments.get("properties", {})
    if typeof(properties) == TYPE_DICTIONARY and not properties.is_empty():
        var apply_result := _apply_properties(resource, properties)
        if not bool(apply_result.get("ok", false)):
            return apply_result

    var save_error := ResourceSaver.save(resource, resource_path)
    if save_error != OK:
        return {
            "ok": false,
            "error": "Could not save resource to %s (error %d)." % [resource_path, save_error],
        }

    return {
        "ok": true,
        "result": _serialize_resource(resource),
    }


func _cmd_script_create_from_template(arguments: Dictionary) -> Dictionary:
    var script_path := _normalize_resource_path(String(arguments.get("path", "")), ".gd")
    if script_path.is_empty():
        return {
            "ok": false,
            "error": "script.create_from_template requires a path.",
        }

    var ensure_error := _ensure_res_directory(script_path)
    if ensure_error != OK:
        return {
            "ok": false,
            "error": "Could not create directory for %s (error %d)." % [script_path, ensure_error],
        }

    var script := GDScript.new()
    script.source_code = _build_script_source(
        String(arguments.get("base_type", "Node")),
        String(arguments.get("class_name", "")),
        bool(arguments.get("tool", false)),
        String(arguments.get("body", ""))
    )

    var save_error := ResourceSaver.save(script, script_path)
    if save_error != OK:
        return {
            "ok": false,
            "error": "Could not save script to %s (error %d)." % [script_path, save_error],
        }

    var saved_script: Script = ResourceLoader.load(
        script_path,
        "Script",
        ResourceLoader.CACHE_MODE_REPLACE
    ) as Script
    if saved_script == null:
        return {
            "ok": false,
            "error": "Script was saved but could not be reloaded from %s." % script_path,
        }

    var reload_error := saved_script.reload()
    if reload_error != OK:
        return {
            "ok": false,
            "error": "Script saved but failed to compile with error %d." % reload_error,
        }

    if bool(arguments.get("edit", false)):
        _plugin.get_editor_interface().edit_script(saved_script)

    return {
        "ok": true,
        "result": _serialize_resource(saved_script),
    }


func _cmd_script_attach_to_node(arguments: Dictionary) -> Dictionary:
    return _attach_script_to_node(
        String(arguments.get("node_path", "")),
        String(arguments.get("script_path", "")),
        bool(arguments.get("edit_script", false))
    )


func _cmd_script_reload_project(arguments: Dictionary) -> Dictionary:
    var requested_path := _normalize_resource_path(String(arguments.get("path", "")), ".gd")
    var script_paths := []
    if requested_path.is_empty():
        _collect_project_files("res://", ".gd", script_paths)
    else:
        script_paths.append(requested_path)

    var reloaded := []
    var failures := []
    for script_path_variant in script_paths:
        var script_path := String(script_path_variant)
        var script: Script = ResourceLoader.load(
            script_path,
            "Script",
            ResourceLoader.CACHE_MODE_REPLACE
        ) as Script
        if script == null:
            failures.append({
                "path": script_path,
                "error": "Could not load script.",
            })
            continue
        var reload_error := script.reload()
        if reload_error != OK:
            failures.append({
                "path": script_path,
                "error": "Reload failed with error %d." % reload_error,
            })
            continue
        reloaded.append(script_path)

    return {
        "ok": failures.is_empty(),
        "result": {
            "reloaded": reloaded,
            "failures": failures,
        },
        "error": "" if failures.is_empty() else "One or more scripts failed to reload.",
    }


func _cmd_editor_open_script(arguments: Dictionary) -> Dictionary:
    var script_path := _normalize_resource_path(String(arguments.get("path", "")), ".gd")
    if script_path.is_empty():
        return {
            "ok": false,
            "error": "editor.open_script requires a path.",
        }

    var script: Script = ResourceLoader.load(
        script_path,
        "Script",
        ResourceLoader.CACHE_MODE_REPLACE
    ) as Script
    if script == null:
        return {
            "ok": false,
            "error": "Could not load script at %s." % script_path,
        }

    _plugin.get_editor_interface().edit_script(
        script,
        int(arguments.get("line", -1)),
        int(arguments.get("column", 0)),
        bool(arguments.get("focus", true))
    )

    return {
        "ok": true,
        "result": _serialize_resource(script),
    }


func _cmd_project_run(arguments: Dictionary) -> Dictionary:
    var editor_interface := _plugin.get_editor_interface()
    var mode := String(arguments.get("mode", "current")).strip_edges().to_lower()

    match mode:
        "", "current":
            editor_interface.play_current_scene()
        "main":
            editor_interface.play_main_scene()
        "custom":
            var scene_path := _normalize_scene_path(String(arguments.get("path", "")))
            if scene_path.is_empty():
                return {
                    "ok": false,
                    "error": "project.run with mode 'custom' requires a path.",
                }
            editor_interface.play_custom_scene(scene_path)
        _:
            return {
                "ok": false,
                "error": "Unsupported project.run mode '%s'." % mode,
            }

    return {
        "ok": true,
        "result": {
            "is_playing_scene": editor_interface.is_playing_scene(),
            "playing_scene": editor_interface.get_playing_scene(),
            "mode": mode if not mode.is_empty() else "current",
        },
    }


func _cmd_project_stop(_arguments: Dictionary) -> Dictionary:
    var editor_interface := _plugin.get_editor_interface()
    editor_interface.stop_playing_scene()
    return {
        "ok": true,
        "result": {
            "is_playing_scene": editor_interface.is_playing_scene(),
            "playing_scene": editor_interface.get_playing_scene(),
        },
    }


func _cmd_debug_get_selected_node(arguments: Dictionary) -> Dictionary:
    var selected_nodes: Array = _plugin.get_editor_interface().get_selection().get_selected_nodes()
    if selected_nodes.is_empty():
        return {
            "ok": false,
            "error": "No nodes are currently selected in the editor.",
        }

    if bool(arguments.get("all", false)):
        var serialized_nodes := []
        for node in selected_nodes:
            serialized_nodes.append(_serialize_node(node))
        return {
            "ok": true,
            "result": {
                "count": serialized_nodes.size(),
                "nodes": serialized_nodes,
            },
        }

    return {
        "ok": true,
        "result": _serialize_node(selected_nodes[0]),
    }


func _cmd_greybox_ensure_root(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var greybox_result := _ensure_greybox_root(scene_root, arguments, true)
    if not bool(greybox_result.get("ok", false)):
        return greybox_result

    var greybox_root: CSGCombiner3D = greybox_result["node"]
    var root_changed := _configure_greybox_root(greybox_root, arguments, bool(greybox_result.get("created", false)))
    if bool(greybox_result.get("created", false)) or root_changed:
        _mark_scene_edited(scene_root)
    _plugin.get_editor_interface().edit_node(greybox_root)

    return {
        "ok": true,
        "result": {
            "node": _serialize_node(greybox_root),
            "created": bool(greybox_result.get("created", false)),
            "use_collision": greybox_root.use_collision,
            "collision_layer": greybox_root.collision_layer,
            "collision_mask": greybox_root.collision_mask,
            "collision_priority": greybox_root.collision_priority,
        },
    }


func _cmd_greybox_add_box(arguments: Dictionary) -> Dictionary:
    return _cmd_greybox_box(arguments, CSGShape3D.OPERATION_UNION)


func _cmd_greybox_add_platform(arguments: Dictionary) -> Dictionary:
    var width := float(arguments.get("width", 6.0))
    var depth := float(arguments.get("depth", 6.0))
    var thickness := float(arguments.get("thickness", 0.5))
    if width <= 0.0 or depth <= 0.0 or thickness <= 0.0:
        return {
            "ok": false,
            "error": "greybox.add_platform requires positive width, depth, and thickness.",
        }

    var box_arguments := arguments.duplicate(true)
    if not box_arguments.has("name") or String(box_arguments.get("name", "")).strip_edges().is_empty():
        box_arguments["name"] = "Platform"
    box_arguments["size"] = {
        "__type": "Vector3",
        "x": width,
        "y": thickness,
        "z": depth,
    }
    return _cmd_greybox_box(box_arguments, CSGShape3D.OPERATION_UNION)


func _cmd_greybox_add_ramp(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var width := float(arguments.get("width", 3.0))
    var height := float(arguments.get("height", 1.5))
    var length := float(arguments.get("length", 6.0))
    if width <= 0.0 or height <= 0.0 or length <= 0.0:
        return {
            "ok": false,
            "error": "greybox.add_ramp requires positive width, height, and length.",
        }

    var direction := _normalize_greybox_direction(String(arguments.get("direction", "+x")))
    if direction.is_empty():
        return {
            "ok": false,
            "error": "greybox.add_ramp direction must be one of +x, -x, +z, or -z.",
        }

    var greybox_result := _ensure_greybox_root(scene_root, arguments, true)
    if not bool(greybox_result.get("ok", false)):
        return greybox_result

    var greybox_root: CSGCombiner3D = greybox_result["node"]
    var ramp_group := CSGCombiner3D.new()
    var ramp_name := String(arguments.get("name", "")).strip_edges()
    if ramp_name.is_empty():
        ramp_name = _next_greybox_box_name(greybox_root, "Ramp")
    ramp_group.name = ramp_name
    ramp_group.operation = CSGShape3D.OPERATION_UNION
    ramp_group.position = _coerce_vector3(arguments.get("position", {}), Vector3.ZERO)
    ramp_group.rotation_degrees = _build_ramp_rotation(direction, arguments.get("rotation_degrees", {}))
    ramp_group.scale = _coerce_vector3(arguments.get("scale", {}), Vector3.ONE)

    var material_result := _build_greybox_material(arguments)
    if not bool(material_result.get("ok", false)):
        ramp_group.free()
        return material_result
    var material: Material = material_result.get("material", null)

    var ramp_body := CSGPolygon3D.new()
    ramp_body.name = "Body"
    ramp_body.operation = CSGShape3D.OPERATION_UNION
    ramp_body.mode = CSGPolygon3D.MODE_DEPTH
    ramp_body.depth = width
    ramp_body.smooth_faces = false
    ramp_body.polygon = PackedVector2Array([
        Vector2(0.0, 0.0),
        Vector2(length, 0.0),
        Vector2(length, height),
    ])
    ramp_body.position = Vector3(0.0, 0.0, width * 0.5)
    if material != null:
        ramp_body.material = material

    greybox_root.add_child(ramp_group)
    ramp_group.owner = scene_root
    ramp_group.add_child(ramp_body)
    ramp_body.owner = scene_root

    var root_changed := _configure_greybox_root(
        greybox_root,
        arguments,
        bool(greybox_result.get("created", false))
    )
    _plugin.get_editor_interface().edit_node(ramp_group)
    _mark_scene_edited(scene_root)

    return {
        "ok": true,
        "result": {
            "root": _serialize_node(greybox_root),
            "node": _serialize_node(ramp_group),
            "body": _serialize_node(ramp_body),
            "width": width,
            "height": height,
            "length": length,
            "direction": direction,
            "created_root": bool(greybox_result.get("created", false)),
            "updated_root": root_changed,
            "material": _serialize_resource(material) if material != null else {},
        },
    }


func _cmd_greybox_subtract_box(arguments: Dictionary) -> Dictionary:
    return _cmd_greybox_box(arguments, CSGShape3D.OPERATION_SUBTRACTION)


func _cmd_greybox_add_stairs(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var step_count := int(arguments.get("step_count", 6))
    if step_count <= 0:
        return {
            "ok": false,
            "error": "greybox.add_stairs requires step_count greater than zero.",
        }

    var step_width := float(arguments.get("step_width", 3.0))
    var step_height := float(arguments.get("step_height", 0.35))
    var step_depth := float(arguments.get("step_depth", 0.45))
    if step_width <= 0.0 or step_height <= 0.0 or step_depth <= 0.0:
        return {
            "ok": false,
            "error": "greybox.add_stairs requires positive step_width, step_height, and step_depth.",
        }

    var direction := _normalize_greybox_direction(String(arguments.get("direction", "+z")))
    if direction.is_empty():
        return {
            "ok": false,
            "error": "greybox.add_stairs direction must be one of +x, -x, +z, or -z.",
        }

    var greybox_result := _ensure_greybox_root(scene_root, arguments, true)
    if not bool(greybox_result.get("ok", false)):
        return greybox_result

    var greybox_root: CSGCombiner3D = greybox_result["node"]
    var stairs := CSGCombiner3D.new()
    var stairs_name := String(arguments.get("name", "")).strip_edges()
    if stairs_name.is_empty():
        stairs_name = _next_greybox_box_name(greybox_root, "Stairs")
    stairs.name = stairs_name
    stairs.operation = CSGShape3D.OPERATION_UNION
    stairs.position = _coerce_vector3(arguments.get("position", {}), Vector3.ZERO)
    stairs.rotation_degrees = _coerce_vector3(arguments.get("rotation_degrees", {}), Vector3.ZERO)
    stairs.scale = _coerce_vector3(arguments.get("scale", {}), Vector3.ONE)

    var material_result := _build_greybox_material(arguments)
    if not bool(material_result.get("ok", false)):
        stairs.free()
        return material_result
    var material: Material = material_result.get("material", null)

    greybox_root.add_child(stairs)
    stairs.owner = scene_root

    var serialized_steps := []
    for index in range(step_count):
        var step := CSGBox3D.new()
        step.name = "Step%d" % (index + 1)
        step.operation = CSGShape3D.OPERATION_UNION
        step.size = Vector3(
            step_width,
            step_height * float(index + 1),
            step_depth
        )
        step.position = _build_stair_step_position(direction, step_height, step_depth, index)
        if material != null:
            step.material = material
        stairs.add_child(step)
        step.owner = scene_root
        serialized_steps.append(_serialize_node(step))

    var root_changed := _configure_greybox_root(
        greybox_root,
        arguments,
        bool(greybox_result.get("created", false))
    )
    _plugin.get_editor_interface().edit_node(stairs)
    _mark_scene_edited(scene_root)

    return {
        "ok": true,
        "result": {
            "root": _serialize_node(greybox_root),
            "node": _serialize_node(stairs),
            "steps": serialized_steps,
            "step_count": step_count,
            "step_width": step_width,
            "step_height": step_height,
            "step_depth": step_depth,
            "direction": direction,
            "created_root": bool(greybox_result.get("created", false)),
            "updated_root": root_changed,
            "material": _serialize_resource(material) if material != null else {},
        },
    }


func _cmd_greybox_box(arguments: Dictionary, operation: int) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var greybox_result := _ensure_greybox_root(scene_root, arguments, true)
    if not bool(greybox_result.get("ok", false)):
        return greybox_result

    var greybox_root: CSGCombiner3D = greybox_result["node"]
    if operation == CSGShape3D.OPERATION_SUBTRACTION and _count_greybox_shapes(greybox_root) == 0:
        return {
            "ok": false,
            "error": "greybox.subtract_box needs existing additive geometry before carving.",
        }

    var box := CSGBox3D.new()
    var box_name := String(arguments.get("name", "")).strip_edges()
    if box_name.is_empty():
        box_name = _next_greybox_box_name(
            greybox_root,
            "Cut" if operation == CSGShape3D.OPERATION_SUBTRACTION else "Block"
        )
    box.name = box_name
    box.operation = operation
    box.size = _coerce_vector3(arguments.get("size", {}), Vector3(4.0, 2.0, 4.0))
    box.position = _coerce_vector3(arguments.get("position", {}), Vector3.ZERO)
    box.rotation_degrees = _coerce_vector3(arguments.get("rotation_degrees", {}), Vector3.ZERO)
    box.scale = _coerce_vector3(arguments.get("scale", {}), Vector3.ONE)

    var material_result := _build_greybox_material(arguments)
    if not bool(material_result.get("ok", false)):
        box.free()
        return material_result
    var material: Material = material_result.get("material", null)
    if material != null:
        box.material = material

    greybox_root.add_child(box)
    box.owner = scene_root

    var root_changed := _configure_greybox_root(greybox_root, arguments, bool(greybox_result.get("created", false)))
    _plugin.get_editor_interface().edit_node(box)
    _mark_scene_edited(scene_root)

    return {
        "ok": true,
        "result": {
            "root": _serialize_node(greybox_root),
            "node": _serialize_node(box),
            "operation": _stringify_greybox_operation(operation),
            "created_root": bool(greybox_result.get("created", false)),
            "updated_root": root_changed,
            "material": _serialize_resource(material) if material != null else {},
        },
    }


func _cmd_greybox_clear(arguments: Dictionary) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var greybox_result := _ensure_greybox_root(scene_root, arguments, false)
    if not bool(greybox_result.get("ok", false)):
        return greybox_result

    var greybox_root: CSGCombiner3D = greybox_result["node"]
    var deleted_nodes := []
    for child in greybox_root.get_children():
        if child is Node:
            deleted_nodes.append(_serialize_node(child))
            greybox_root.remove_child(child)
            child.queue_free()

    var delete_root := bool(arguments.get("delete_root", false))
    if delete_root:
        var serialized_root := _serialize_node(greybox_root)
        var parent := greybox_root.get_parent()
        if parent != null:
            parent.remove_child(greybox_root)
        greybox_root.queue_free()
        _mark_scene_edited(scene_root)
        return {
            "ok": true,
            "result": {
                "deleted_root": serialized_root,
                "cleared_count": deleted_nodes.size(),
                "cleared": deleted_nodes,
            },
        }

    _plugin.get_editor_interface().edit_node(greybox_root)
    _mark_scene_edited(scene_root)
    return {
        "ok": true,
        "result": {
            "root": _serialize_node(greybox_root),
            "cleared_count": deleted_nodes.size(),
            "cleared": deleted_nodes,
        },
    }


func _cmd_system_ping(_arguments: Dictionary) -> Dictionary:
    return {
        "ok": true,
        "result": {
            "message": "pong",
            "engine_version": Engine.get_version_info(),
            "platform": OS.get_name(),
            "is_playing_scene": _plugin.get_editor_interface().is_playing_scene(),
            "tool_count": command_count(),
        },
    }


func _cmd_viewport_capture_screenshot(arguments: Dictionary) -> Dictionary:
    var relative_path := _normalize_resource_path(
        String(arguments.get("path", "res://artifacts/screenshots/editor_viewport.png")),
        ".png"
    )
    if relative_path.is_empty():
        return {
            "ok": false,
            "error": "viewport.capture_screenshot requires a valid output path.",
        }

    var ensure_error := _ensure_res_directory(relative_path)
    if ensure_error != OK:
        return {
            "ok": false,
            "error": "Could not create directory for %s (error %d)." % [relative_path, ensure_error],
        }

    var editor_interface := _plugin.get_editor_interface()
    var viewport_kind := String(arguments.get("viewport", "editor_3d")).strip_edges().to_lower()
    var viewport_index := int(arguments.get("viewport_index", 0))
    var target_viewport: Viewport = null
    match viewport_kind:
        "editor_2d":
            target_viewport = editor_interface.get_editor_viewport_2d()
        _:
            target_viewport = editor_interface.get_editor_viewport_3d(viewport_index)
            viewport_kind = "editor_3d"

    if target_viewport == null:
        return {
            "ok": false,
            "error": "Could not resolve target viewport.",
        }

    var image := target_viewport.get_texture().get_image()
    if image == null:
        return {
            "ok": false,
            "error": "Viewport did not return an image.",
        }

    var absolute_path := ProjectSettings.globalize_path(relative_path)
    var save_error := image.save_png(absolute_path)
    if save_error != OK:
        return {
            "ok": false,
            "error": "Failed to save screenshot to %s (error %d)." % [relative_path, save_error],
        }

    return {
        "ok": true,
        "result": {
            "path": relative_path,
            "absolute_path": absolute_path,
            "viewport": viewport_kind,
            "viewport_index": viewport_index,
            "width": image.get_width(),
            "height": image.get_height(),
        },
    }


func _serialize_node(node: Node) -> Dictionary:
    var children: Array[Dictionary] = []
    for child in node.get_children():
        if child is Node:
            children.append(_serialize_node(child))

    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    var scene_relative_path := "."
    if scene_root != null and node != scene_root:
        scene_relative_path = str(scene_root.get_path_to(node))

    var owner_path := ""
    if node.owner != null:
        if scene_root != null and node.owner != scene_root:
            owner_path = str(scene_root.get_path_to(node.owner))
        elif scene_root != null:
            owner_path = "."

    return {
        "name": node.name,
        "type": node.get_class(),
        "path": scene_relative_path,
        "absolute_path": str(node.get_path()),
        "owner_path": owner_path,
        "children": children,
    }


func _serialize_resource(resource: Resource, property_names = []) -> Dictionary:
    return {
        "class": resource.get_class(),
        "path": resource.resource_path,
        "properties": _serialize_object_properties(resource, property_names, true),
    }


func _instantiate_node_type(type_name: String) -> Dictionary:
    if not ClassDB.class_exists(type_name):
        return {
            "ok": false,
            "error": "Unknown Godot class '%s'." % type_name,
        }

    var instance = ClassDB.instantiate(type_name)
    if instance == null:
        return {
            "ok": false,
            "error": "Godot could not instantiate '%s'." % type_name,
        }
    if not (instance is Node):
        if instance is Object:
            instance.free()
        return {
            "ok": false,
            "error": "Class '%s' is not a Node-derived type." % type_name,
        }

    return {
        "ok": true,
        "node": instance,
    }


func _instantiate_resource_type(type_name: String) -> Dictionary:
    if not ClassDB.class_exists(type_name):
        return {
            "ok": false,
            "error": "Unknown Godot class '%s'." % type_name,
        }

    var instance = ClassDB.instantiate(type_name)
    if instance == null:
        return {
            "ok": false,
            "error": "Godot could not instantiate '%s'." % type_name,
        }
    if not (instance is Resource):
        if instance is Object:
            instance.free()
        return {
            "ok": false,
            "error": "Class '%s' is not a Resource-derived type." % type_name,
        }

    return {
        "ok": true,
        "resource": instance,
    }


func _resolve_node(scene_root: Node, node_path: String) -> Node:
    if node_path.is_empty() or node_path == ".":
        return scene_root

    if node_path.begins_with("/"):
        return _plugin.get_tree().root.get_node_or_null(node_path)

    return scene_root.get_node_or_null(node_path)


func _normalize_scene_path(raw_path: String) -> String:
    return _normalize_resource_path(raw_path, ".tscn")


func _normalize_resource_path(raw_path: String, default_extension = "") -> String:
    var path := raw_path.strip_edges()
    if path.is_empty():
        return ""
    if not path.begins_with("res://"):
        while path.begins_with("/"):
            path = path.substr(1)
        path = "res://" + path
    if not default_extension.is_empty() and path.get_extension().is_empty():
        path += default_extension
    return path


func _ensure_res_directory(res_path: String) -> int:
    var base_dir := res_path.get_base_dir()
    if base_dir.is_empty() or base_dir == "res://":
        return OK
    return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))


func _apply_properties(target: Object, raw_properties: Dictionary) -> Dictionary:
    var prepare_result := _prepare_properties(target, raw_properties)
    if not bool(prepare_result.get("ok", false)):
        return prepare_result

    var prepared_values: Dictionary = prepare_result.get("values", {})
    var applied := {}
    for property_key_variant in prepared_values.keys():
        var property_key := String(property_key_variant)
        var coerced_value = prepared_values[property_key_variant]
        _set_object_property(target, property_key, coerced_value)
        applied[property_key] = _serialize_variant(target.get(property_key))

    return {
        "ok": true,
        "applied": applied,
    }


func _prepare_properties(target: Object, raw_properties: Dictionary) -> Dictionary:
    var prepared_values := {}
    for property_key_variant in raw_properties.keys():
        var property_key := String(property_key_variant)
        var property_info := _get_property_info(target, property_key)
        if property_info.is_empty():
            return {
                "ok": false,
                "error": "Property '%s' does not exist on %s." % [property_key, target.get_class()],
            }
        var property_type := int(property_info.get("type", TYPE_NIL))
        var current_value = target.get(property_key)
        prepared_values[property_key] = _coerce_property_value(raw_properties[property_key_variant], property_type, current_value)

    return {
        "ok": true,
        "values": prepared_values,
    }


func _set_object_property(target: Object, property_key: String, value) -> void:
    if target is Node3D:
        var node3d := target as Node3D
        match property_key:
            "position":
                node3d.set_position(value)
                return
            "rotation":
                node3d.set_rotation(value)
                return
            "rotation_degrees":
                node3d.set_rotation_degrees(value)
                return
            "scale":
                node3d.set_scale(value)
                return
            "transform":
                node3d.set_transform(value)
                return
            "basis":
                node3d.set_basis(value)
                return
            "quaternion":
                node3d.set_quaternion(value)
                return
            "global_position":
                node3d.set_global_position(value)
                return
            "global_basis":
                node3d.set_global_basis(value)
                return
            "global_rotation":
                node3d.set_global_rotation(value)
                return
            "global_rotation_degrees":
                node3d.set_global_rotation_degrees(value)
                return
            _:
                pass

    target.set(property_key, value)


func _has_property(target: Object, property_name: String) -> bool:
    return not _get_property_info(target, property_name).is_empty()


func _get_property_info(target: Object, property_name: String) -> Dictionary:
    for property_info in target.get_property_list():
        if String(property_info.get("name", "")) == property_name:
            return property_info
    return {}


func _coerce_property_value(raw_value, property_type: int, current_value = null):
    var coerced_value = _coerce_variant(raw_value)
    if typeof(coerced_value) != TYPE_DICTIONARY:
        return coerced_value

    var dictionary_value: Dictionary = coerced_value
    match property_type:
        TYPE_COLOR:
            return _coerce_color(dictionary_value, current_value if current_value is Color else Color.WHITE)
        TYPE_VECTOR2:
            return _coerce_vector2(dictionary_value, current_value if current_value is Vector2 else Vector2.ZERO)
        TYPE_VECTOR3:
            return _coerce_vector3(dictionary_value, current_value if current_value is Vector3 else Vector3.ZERO)
        TYPE_VECTOR2I:
            return _coerce_vector2i(dictionary_value, current_value if current_value is Vector2i else Vector2i.ZERO)
        TYPE_VECTOR3I:
            return _coerce_vector3i(dictionary_value, current_value if current_value is Vector3i else Vector3i.ZERO)
        TYPE_RECT2:
            return _coerce_rect2(dictionary_value, current_value if current_value is Rect2 else Rect2())
        TYPE_QUATERNION:
            return _coerce_quaternion(dictionary_value, current_value if current_value is Quaternion else Quaternion.IDENTITY)
        TYPE_BASIS:
            return _coerce_basis(dictionary_value, current_value if current_value is Basis else Basis.IDENTITY)
        TYPE_TRANSFORM3D:
            return _coerce_transform3d(dictionary_value, current_value if current_value is Transform3D else Transform3D.IDENTITY)
        _:
            return coerced_value


func _serialize_object_properties(target: Object, property_names = [], storage_only = true) -> Dictionary:
    var requested_names := {}
    if typeof(property_names) == TYPE_ARRAY:
        for property_name_variant in property_names:
            requested_names[String(property_name_variant)] = true

    var values := {}
    for property_info in target.get_property_list():
        var property_name := String(property_info.get("name", ""))
        if property_name.is_empty():
            continue

        var usage := int(property_info.get("usage", 0))
        if storage_only and (usage & PROPERTY_USAGE_STORAGE) == 0:
            continue
        if not requested_names.is_empty() and not requested_names.has(property_name):
            continue

        values[property_name] = _serialize_variant(target.get(property_name))

    if not requested_names.is_empty():
        for requested_name_variant in requested_names.keys():
            var requested_name := String(requested_name_variant)
            if not values.has(requested_name) and _has_property(target, requested_name):
                values[requested_name] = _serialize_variant(target.get(requested_name))

    return values


func _attach_script_to_node(node_path: String, script_path: String, edit_script = false) -> Dictionary:
    var scene_root := _plugin.get_editor_interface().get_edited_scene_root()
    if scene_root == null:
        return {
            "ok": false,
            "error": "No edited scene root is currently open.",
        }

    var resolved_node_path := node_path.strip_edges()
    var node := _resolve_node(scene_root, resolved_node_path)
    if node == null:
        return {
            "ok": false,
            "error": "Could not resolve node '%s'." % resolved_node_path,
        }

    var resolved_script_path := _normalize_resource_path(script_path, ".gd")
    if resolved_script_path.is_empty():
        return {
            "ok": false,
            "error": "A valid script path is required.",
        }

    var script: Script = ResourceLoader.load(
        resolved_script_path,
        "Script",
        ResourceLoader.CACHE_MODE_REPLACE
    ) as Script
    if script == null:
        return {
            "ok": false,
            "error": "Could not load script at %s." % resolved_script_path,
        }

    var base_type := String(script.get_instance_base_type())
    if not base_type.is_empty() and not node.is_class(base_type):
        return {
            "ok": false,
            "error": "Script base type '%s' is incompatible with node type '%s'." % [base_type, node.get_class()],
        }

    node.set_script(script)
    _mark_scene_edited(scene_root)
    if edit_script:
        _plugin.get_editor_interface().edit_script(script)

    return {
        "ok": true,
        "result": {
            "node": _serialize_node(node),
            "script": _serialize_resource(script),
        },
    }


func _mark_scene_edited(scene_root: Node) -> void:
    var editor_interface := _plugin.get_editor_interface()
    editor_interface.set_object_edited(scene_root, true)
    editor_interface.mark_scene_as_unsaved()


func _ensure_greybox_root(scene_root: Node, arguments: Dictionary, create_if_missing = true) -> Dictionary:
    var explicit_path := String(arguments.get("greybox_path", "")).strip_edges()
    if not explicit_path.is_empty():
        var explicit_node := _resolve_node(scene_root, explicit_path)
        if explicit_node == null:
            return {
                "ok": false,
                "error": "Could not resolve greybox root '%s'." % explicit_path,
            }
        if not (explicit_node is CSGCombiner3D):
            return {
                "ok": false,
                "error": "Node '%s' is not a CSGCombiner3D." % explicit_path,
            }
        return {
            "ok": true,
            "node": explicit_node,
            "created": false,
        }

    var parent_path := String(arguments.get("parent_path", "")).strip_edges()
    var parent_node := _resolve_node(scene_root, parent_path)
    if parent_node == null:
        return {
            "ok": false,
            "error": "Could not resolve greybox parent '%s'." % parent_path,
        }

    var root_name := String(arguments.get("root_name", "Greybox")).strip_edges()
    if root_name.is_empty():
        root_name = "Greybox"

    var existing_node := parent_node.get_node_or_null(NodePath(root_name))
    if existing_node != null:
        if not (existing_node is CSGCombiner3D):
            return {
                "ok": false,
                "error": "Existing node '%s' is not a CSGCombiner3D." % root_name,
            }
        return {
            "ok": true,
            "node": existing_node,
            "created": false,
        }

    if not create_if_missing:
        return {
            "ok": false,
            "error": "Greybox root '%s' does not exist." % root_name,
        }

    var greybox_root := CSGCombiner3D.new()
    greybox_root.name = root_name
    parent_node.add_child(greybox_root)
    greybox_root.owner = parent_node.owner if parent_node.owner != null else scene_root
    return {
        "ok": true,
        "node": greybox_root,
        "created": true,
    }


func _configure_greybox_root(root: CSGCombiner3D, arguments: Dictionary, created: bool) -> bool:
    var changed := false
    if created or arguments.has("use_collision"):
        var use_collision := bool(arguments.get("use_collision", true))
        if root.use_collision != use_collision:
            root.use_collision = use_collision
            changed = true
    if created or arguments.has("collision_layer"):
        var collision_layer := int(arguments.get("collision_layer", 1))
        if root.collision_layer != collision_layer:
            root.collision_layer = collision_layer
            changed = true
    if created or arguments.has("collision_mask"):
        var collision_mask := int(arguments.get("collision_mask", 1))
        if root.collision_mask != collision_mask:
            root.collision_mask = collision_mask
            changed = true
    if created or arguments.has("collision_priority"):
        var collision_priority := float(arguments.get("collision_priority", 1.0))
        if root.collision_priority != collision_priority:
            root.collision_priority = collision_priority
            changed = true
    return changed


func _normalize_greybox_direction(raw_direction: String) -> String:
    var direction := raw_direction.strip_edges().to_lower()
    match direction:
        "x", "+x", "right":
            return "+x"
        "-x", "left":
            return "-x"
        "z", "+z", "forward":
            return "+z"
        "-z", "back", "backward":
            return "-z"
        _:
            return ""


func _build_ramp_rotation(direction: String, rotation_value) -> Vector3:
    var rotation_degrees := _coerce_vector3(rotation_value, Vector3.ZERO)
    rotation_degrees.y += _yaw_for_greybox_direction(direction)
    return rotation_degrees


func _yaw_for_greybox_direction(direction: String) -> float:
    match direction:
        "+x":
            return 0.0
        "-x":
            return 180.0
        "+z":
            return -90.0
        "-z":
            return 90.0
        _:
            return 0.0


func _build_stair_step_position(direction: String, step_height: float, step_depth: float, index: int) -> Vector3:
    var rise := step_height * float(index + 1) * 0.5
    var run := step_depth * (float(index) + 0.5)
    match direction:
        "+x":
            return Vector3(run, rise, 0.0)
        "-x":
            return Vector3(-run, rise, 0.0)
        "-z":
            return Vector3(0.0, rise, -run)
        _:
            return Vector3(0.0, rise, run)


func _count_greybox_shapes(root: CSGCombiner3D) -> int:
    var shape_count := 0
    for child in root.get_children():
        if child is CSGShape3D:
            shape_count += 1
    return shape_count


func _next_greybox_box_name(root: Node, prefix: String) -> String:
    var index := 1
    while true:
        var candidate := "%s%d" % [prefix, index]
        if root.get_node_or_null(NodePath(candidate)) == null:
            return candidate
        index += 1
    return prefix


func _build_greybox_material(arguments: Dictionary) -> Dictionary:
    var material_path := _normalize_resource_path(String(arguments.get("material_path", "")))
    if not material_path.is_empty():
        var loaded_material := ResourceLoader.load(
            material_path,
            "Material",
            ResourceLoader.CACHE_MODE_REPLACE
        ) as Material
        if loaded_material == null:
            return {
                "ok": false,
                "error": "Could not load material at %s." % material_path,
            }
        return {
            "ok": true,
            "material": loaded_material,
        }

    if not arguments.has("color"):
        return {
            "ok": true,
            "material": null,
        }

    var color_value = _coerce_variant(arguments.get("color"))
    if not (color_value is Color):
        return {
            "ok": false,
            "error": "greybox color must be a serialized Color value.",
        }

    var material := StandardMaterial3D.new()
    material.albedo_color = color_value
    material.roughness = 1.0
    return {
        "ok": true,
        "material": material,
    }


func _coerce_vector3(value, fallback: Vector3) -> Vector3:
    if value == null:
        return fallback
    var coerced_value = _coerce_variant(value)
    if coerced_value is Vector3:
        return coerced_value
    return fallback


func _stringify_greybox_operation(operation: int) -> String:
    match operation:
        CSGShape3D.OPERATION_SUBTRACTION:
            return "subtraction"
        CSGShape3D.OPERATION_INTERSECTION:
            return "intersection"
        _:
            return "union"


func _search_nodes(root: Node, criteria: Dictionary, results: Array, max_results: int) -> void:
    if results.size() >= max_results:
        return

    if _node_matches(root, criteria):
        results.append(_serialize_node(root))
        if results.size() >= max_results:
            return

    for child in root.get_children():
        if child is Node:
            _search_nodes(child, criteria, results, max_results)
            if results.size() >= max_results:
                return


func _node_matches(node: Node, criteria: Dictionary) -> bool:
    var exact_name := String(criteria.get("exact_name", ""))
    if not exact_name.is_empty() and node.name != exact_name:
        return false

    var name_contains := String(criteria.get("name_contains", ""))
    if not name_contains.is_empty() and node.name.findn(name_contains) == -1:
        return false

    var type_name := String(criteria.get("type", ""))
    if not type_name.is_empty() and not node.is_class(type_name):
        return false

    var script_path := String(criteria.get("script_path", ""))
    if not script_path.is_empty():
        var script: Script = node.get_script() as Script
        if script == null or String(script.resource_path) != script_path:
            return false

    return true


func _collect_project_files(base_path: String, extension: String, out_paths: Array) -> void:
    var dir := DirAccess.open(base_path)
    if dir == null:
        return

    dir.list_dir_begin()
    var entry := dir.get_next()
    while not entry.is_empty():
        if entry.begins_with("."):
            entry = dir.get_next()
            continue

        var child_path := base_path.path_join(entry)
        if dir.current_is_dir():
            _collect_project_files(child_path, extension, out_paths)
        elif extension.is_empty() or entry.ends_with(extension):
            out_paths.append(child_path)
        entry = dir.get_next()

    dir.list_dir_end()


func _build_script_source(base_type: String, global_class_name: String, use_tool: bool, body: String) -> String:
    var lines := []
    if use_tool:
        lines.append("@tool")
    if not global_class_name.strip_edges().is_empty():
        lines.append("class_name %s" % global_class_name.strip_edges())
    lines.append("extends %s" % base_type.strip_edges())
    lines.append("")

    var normalized_body := body
    if normalized_body.strip_edges().is_empty():
        normalized_body = "func _ready() -> void:\n\tpass\n"
    lines.append(normalized_body.strip_edges(false, true))
    lines.append("")
    return "\n".join(lines)


func _coerce_variant(value):
    match typeof(value):
        TYPE_ARRAY:
            var coerced_array: Array = []
            for item in value:
                coerced_array.append(_coerce_variant(item))
            return coerced_array
        TYPE_DICTIONARY:
            var dictionary_value: Dictionary = value
            var tagged_type := String(dictionary_value.get("__type", ""))
            match tagged_type:
                "Color":
                    return Color(
                        float(dictionary_value.get("r", 1.0)),
                        float(dictionary_value.get("g", 1.0)),
                        float(dictionary_value.get("b", 1.0)),
                        float(dictionary_value.get("a", 1.0))
                    )
                "NodePath":
                    return NodePath(String(dictionary_value.get("value", "")))
                "StringName":
                    return StringName(String(dictionary_value.get("value", "")))
                "Vector2":
                    return Vector2(
                        float(dictionary_value.get("x", 0.0)),
                        float(dictionary_value.get("y", 0.0))
                    )
                "Vector3":
                    return Vector3(
                        float(dictionary_value.get("x", 0.0)),
                        float(dictionary_value.get("y", 0.0)),
                        float(dictionary_value.get("z", 0.0))
                    )
                "Vector2i":
                    return Vector2i(
                        int(dictionary_value.get("x", 0)),
                        int(dictionary_value.get("y", 0))
                    )
                "Vector3i":
                    return Vector3i(
                        int(dictionary_value.get("x", 0)),
                        int(dictionary_value.get("y", 0)),
                        int(dictionary_value.get("z", 0))
                    )
                "Rect2":
                    return Rect2(
                        float(dictionary_value.get("x", 0.0)),
                        float(dictionary_value.get("y", 0.0)),
                        float(dictionary_value.get("width", 0.0)),
                        float(dictionary_value.get("height", 0.0))
                    )
                "Quaternion":
                    return Quaternion(
                        float(dictionary_value.get("x", 0.0)),
                        float(dictionary_value.get("y", 0.0)),
                        float(dictionary_value.get("z", 0.0)),
                        float(dictionary_value.get("w", 1.0))
                    )
                "Basis":
                    return _coerce_basis(dictionary_value, Basis.IDENTITY)
                "Transform3D":
                    return _coerce_transform3d(dictionary_value, Transform3D.IDENTITY)

            var coerced_dict := {}
            for key in dictionary_value.keys():
                coerced_dict[key] = _coerce_variant(dictionary_value[key])
            return coerced_dict
        _:
            return value


func _serialize_variant(value):
    match typeof(value):
        TYPE_COLOR:
            return {
                "__type": "Color",
                "r": value.r,
                "g": value.g,
                "b": value.b,
                "a": value.a,
            }
        TYPE_NODE_PATH:
            return {
                "__type": "NodePath",
                "value": str(value),
            }
        TYPE_STRING_NAME:
            return {
                "__type": "StringName",
                "value": str(value),
            }
        TYPE_VECTOR2:
            return {
                "__type": "Vector2",
                "x": value.x,
                "y": value.y,
            }
        TYPE_VECTOR3:
            return {
                "__type": "Vector3",
                "x": value.x,
                "y": value.y,
                "z": value.z,
            }
        TYPE_VECTOR2I:
            return {
                "__type": "Vector2i",
                "x": value.x,
                "y": value.y,
            }
        TYPE_VECTOR3I:
            return {
                "__type": "Vector3i",
                "x": value.x,
                "y": value.y,
                "z": value.z,
            }
        TYPE_RECT2:
            return {
                "__type": "Rect2",
                "x": value.position.x,
                "y": value.position.y,
                "width": value.size.x,
                "height": value.size.y,
            }
        TYPE_QUATERNION:
            return {
                "__type": "Quaternion",
                "x": value.x,
                "y": value.y,
                "z": value.z,
                "w": value.w,
            }
        TYPE_TRANSFORM3D:
            return {
                "__type": "Transform3D",
                "basis": _serialize_variant(value.basis),
                "origin": _serialize_variant(value.origin),
            }
        TYPE_BASIS:
            return {
                "__type": "Basis",
                "x": _serialize_variant(value.x),
                "y": _serialize_variant(value.y),
                "z": _serialize_variant(value.z),
            }
        TYPE_OBJECT:
            if value == null:
                return null
            if value is Node:
                return {
                    "__type": "NodeRef",
                    "class": value.get_class(),
                    "path": _serialize_node(value).get("path", ""),
                }
            if value is Resource:
                return {
                    "__type": "ResourceRef",
                    "class": value.get_class(),
                    "path": value.resource_path,
                }
            return {
                "__type": "ObjectRef",
                "class": value.get_class(),
            }
        TYPE_ARRAY:
            var serialized_array: Array = []
            for item in value:
                serialized_array.append(_serialize_variant(item))
            return serialized_array
        TYPE_DICTIONARY:
            var serialized_dict := {}
            for key in value.keys():
                serialized_dict[key] = _serialize_variant(value[key])
            return serialized_dict
        _:
            return value


func _coerce_color(value: Dictionary, fallback: Color) -> Color:
    return Color(
        float(value.get("r", fallback.r)),
        float(value.get("g", fallback.g)),
        float(value.get("b", fallback.b)),
        float(value.get("a", fallback.a))
    )


func _coerce_vector2(value: Dictionary, fallback: Vector2) -> Vector2:
    return Vector2(
        float(value.get("x", fallback.x)),
        float(value.get("y", fallback.y))
    )


func _coerce_vector2i(value: Dictionary, fallback: Vector2i) -> Vector2i:
    return Vector2i(
        int(value.get("x", fallback.x)),
        int(value.get("y", fallback.y))
    )


func _coerce_vector3i(value: Dictionary, fallback: Vector3i) -> Vector3i:
    return Vector3i(
        int(value.get("x", fallback.x)),
        int(value.get("y", fallback.y)),
        int(value.get("z", fallback.z))
    )


func _coerce_rect2(value: Dictionary, fallback: Rect2) -> Rect2:
    return Rect2(
        float(value.get("x", fallback.position.x)),
        float(value.get("y", fallback.position.y)),
        float(value.get("width", fallback.size.x)),
        float(value.get("height", fallback.size.y))
    )


func _coerce_quaternion(value: Dictionary, fallback: Quaternion) -> Quaternion:
    return Quaternion(
        float(value.get("x", fallback.x)),
        float(value.get("y", fallback.y)),
        float(value.get("z", fallback.z)),
        float(value.get("w", fallback.w))
    )


func _coerce_basis(value: Dictionary, fallback: Basis) -> Basis:
    return Basis(
        _coerce_vector3(value.get("x", {}), fallback.x),
        _coerce_vector3(value.get("y", {}), fallback.y),
        _coerce_vector3(value.get("z", {}), fallback.z)
    )


func _coerce_transform3d(value: Dictionary, fallback: Transform3D) -> Transform3D:
    return Transform3D(
        _coerce_basis(value.get("basis", {}), fallback.basis),
        _coerce_vector3(value.get("origin", {}), fallback.origin)
    )
