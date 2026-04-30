@tool
extends EditorPlugin

const BridgeClientScript := preload("res://addons/godot_mcp/bridge_client.gd")
const CommandRegistryScript := preload("res://addons/godot_mcp/command_registry.gd")
const DEFAULT_BRIDGE_URL := "ws://127.0.0.1:8765"
const BRIDGE_URL_SETTING := "godot_mcp/bridge_url"
const RUNTIME_LOG_PATH := "user://godot_mcp_runtime.log"

var _bridge_client: RefCounted
var _command_registry: RefCounted
var _dock: Control
var _status_label: Label
var _url_edit: LineEdit
var _tool_count_label: Label
var _log_output: RichTextLabel


func _enter_tree() -> void:
    print("[Godot MCP] Plugin entering tree.")
    _log_runtime("Plugin entering tree.")
    _register_project_settings()
    _command_registry = CommandRegistryScript.new(self)
    _bridge_client = BridgeClientScript.new()
    _bridge_client.setup(_command_registry, _get_configured_bridge_url())
    _bridge_client.connection_state_changed.connect(_on_connection_state_changed)
    _bridge_client.message_logged.connect(_append_log)
    _bridge_client.tools_registered.connect(_on_tools_registered)

    _dock = _build_dock()
    add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
    add_tool_menu_item("Godot MCP Reconnect Bridge", _on_reconnect_pressed)

    _status_label.text = "Disconnected"
    _tool_count_label.text = "Tools: %d" % _command_registry.command_count()
    _url_edit.text = _bridge_client.get_bridge_url()
    _append_log("info", "Plugin booted. Auto-connecting to bridge.")
    set_process(true)
    _start_bridge_runtime()


func _exit_tree() -> void:
    print("[Godot MCP] Plugin exiting tree.")
    _log_runtime("Plugin exiting tree.")
    set_process(false)
    if _bridge_client != null:
        _bridge_client.disconnect_from_bridge()
        _bridge_client = null

    remove_tool_menu_item("Godot MCP Reconnect Bridge")

    if is_instance_valid(_dock):
        remove_control_from_docks(_dock)
        _dock.queue_free()
        _dock = null


func _build_dock() -> Control:
    var panel := PanelContainer.new()
    panel.name = "Godot MCP"
    panel.custom_minimum_size = Vector2(320.0, 220.0)

    var root := VBoxContainer.new()
    root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_theme_constant_override("separation", 8)
    panel.add_child(root)

    var header := Label.new()
    header.text = "Godot MCP Bridge"
    header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(header)

    _status_label = Label.new()
    root.add_child(_status_label)

    _tool_count_label = Label.new()
    root.add_child(_tool_count_label)

    var url_label := Label.new()
    url_label.text = "Bridge URL"
    root.add_child(url_label)

    _url_edit = LineEdit.new()
    _url_edit.placeholder_text = DEFAULT_BRIDGE_URL
    _url_edit.text_submitted.connect(_on_url_submitted)
    root.add_child(_url_edit)

    var buttons := HBoxContainer.new()
    root.add_child(buttons)

    var connect_button := Button.new()
    connect_button.text = "Connect"
    connect_button.pressed.connect(_on_connect_pressed)
    buttons.add_child(connect_button)

    var disconnect_button := Button.new()
    disconnect_button.text = "Disconnect"
    disconnect_button.pressed.connect(_on_disconnect_pressed)
    buttons.add_child(disconnect_button)

    var refresh_button := Button.new()
    refresh_button.text = "Re-register"
    refresh_button.pressed.connect(_on_reregister_pressed)
    buttons.add_child(refresh_button)

    _log_output = RichTextLabel.new()
    _log_output.bbcode_enabled = false
    _log_output.fit_content = false
    _log_output.scroll_following = true
    _log_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(_log_output)

    return panel


func _register_project_settings() -> void:
    if not ProjectSettings.has_setting(BRIDGE_URL_SETTING):
        ProjectSettings.set_setting(BRIDGE_URL_SETTING, DEFAULT_BRIDGE_URL)

    ProjectSettings.set_initial_value(BRIDGE_URL_SETTING, DEFAULT_BRIDGE_URL)
    ProjectSettings.add_property_info({
        "name": BRIDGE_URL_SETTING,
        "type": TYPE_STRING,
        "hint": PROPERTY_HINT_PLACEHOLDER_TEXT,
        "hint_string": DEFAULT_BRIDGE_URL,
    })


func _get_configured_bridge_url() -> String:
    var bridge_url := String(ProjectSettings.get_setting(BRIDGE_URL_SETTING, DEFAULT_BRIDGE_URL)).strip_edges()
    if bridge_url.is_empty():
        return DEFAULT_BRIDGE_URL
    return bridge_url


func _start_bridge_runtime() -> void:
    if _bridge_client == null:
        return

    print("[Godot MCP] Starting bridge runtime.")
    _log_runtime("Starting bridge runtime.")
    _bridge_client.connect_to_bridge()


func _process(delta: float) -> void:
    if _bridge_client != null:
        _bridge_client.tick(delta)


func _on_connect_pressed() -> void:
    _bridge_client.set_bridge_url(_url_edit.text.strip_edges())
    _append_log("info", "Connecting to %s" % _bridge_client.get_bridge_url())
    _bridge_client.connect_to_bridge()


func _on_disconnect_pressed() -> void:
    _append_log("info", "Disconnecting bridge client.")
    _bridge_client.disconnect_from_bridge()


func _on_reconnect_pressed() -> void:
    _on_connect_pressed()


func _on_reregister_pressed() -> void:
    _bridge_client.register_tools()


func _on_url_submitted(new_text: String) -> void:
    _bridge_client.set_bridge_url(new_text.strip_edges())
    _bridge_client.connect_to_bridge()


func _on_connection_state_changed(state: String) -> void:
    _status_label.text = "Status: %s" % state.capitalize()
    _log_runtime("Connection state changed: %s" % state)


func _on_tools_registered(tool_count: int) -> void:
    _tool_count_label.text = "Tools: %d" % tool_count


func _append_log(level: String, message: String) -> void:
    _log_runtime("[%s] %s" % [level.to_upper(), message])
    if not is_instance_valid(_log_output):
        return

    _log_output.append_text("[%s] %s\n" % [level.to_upper(), message])


func _log_runtime(message: String) -> void:
    var file: FileAccess
    if FileAccess.file_exists(RUNTIME_LOG_PATH):
        file = FileAccess.open(RUNTIME_LOG_PATH, FileAccess.READ_WRITE)
        file.seek_end()
    else:
        file = FileAccess.open(RUNTIME_LOG_PATH, FileAccess.WRITE_READ)

    if file == null:
        return

    file.store_line(message)
    file.flush()
