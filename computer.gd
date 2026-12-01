extends Control

signal dialogue_finished
signal closed

var allowed_commands: Array[String] = []
var dialogue_running := false

var fs: Node = null

var output: RichTextLabel
var input: LineEdit
var close_button: Button
var crack_label: Label

var current_path := "/home/user"
var commands: Dictionary = {}

var crack_active := false
var crack_cancel := false
var crack_target := ""
var crack_words_left := 0

const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const GREEN := Color(0.2, 1.0, 0.3)

const NOISE_CHARS := "0123456789ABCDEF!@#$%&*<>/\\|{}[]=+-~"
const STREAM_TICK := 0.06
const CRACK_TIME_BASE := 10.0
const CRACK_TIME_PER_PROT := 0.4
const CRACK_TIME_MIN := 6.0
const CODE_LEN_BASE := 3
const CODE_LEN_MIN := 4
const CODE_LEN_MAX := 6
const CRACK_PAUSE_MIN := 1.2
const CRACK_PAUSE_MAX := 2.0
const STREAM_ROWS := 7

const DISTRICT_ADDRESS := "7F:2A:91"
const DISTRICT_NAME := "SECTOR-01"

var district_connected := false
var current_device_id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	fs = get_node_or_null("/root/VFS")

	if fs == null:
		push_error("VFS Autoload not found. Add filesystem.gd as VFS.")

	_build_ui()
	_register_commands()

	close_button.pressed.connect(func():
		closed.emit()
	)

	input.text_submitted.connect(_on_input_submitted)

	if not AITrace.lockdown_started.is_connected(_on_trace_lockdown):
		AITrace.lockdown_started.connect(_on_trace_lockdown)

	_print_line("[color=green]Terminal started. Type help[/color]")

	call_deferred("_focus_terminal_input")


func _exit_tree() -> void:
	if AITrace.lockdown_started.is_connected(_on_trace_lockdown):
		AITrace.lockdown_started.disconnect(_on_trace_lockdown)


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not is_node_ready():
		return

	if is_visible_in_tree():
		call_deferred("_focus_terminal_input")
	elif crack_active:
		crack_cancel = true


func _register_commands() -> void:
	commands = {
		"help": _cmd_help,
		"clear": _cmd_clear,
		"echo": _cmd_echo,
		"exit": _cmd_exit,
		"ports": _cmd_ports,
		"connect": _cmd_connect,
		"scan": _cmd_scan,
		"map": _cmd_map,
		"hack": _cmd_hack,
		"destroy": _cmd_destroy,
		"ls": _cmd_ls,
		"cd": _cmd_cd,
		"cat": _cmd_cat,
		"pwd": _cmd_pwd,
		"dump": _cmd_dump,
		"team": _cmd_team
	}


func _on_trace_lockdown() -> void:
	crack_target = ""
	crack_cancel = true

	_print_line("")
	_print_line("[color=red]TRACE COMPLETE. The AI found you.[/color]")
	_print_line("[color=red]SECTOR-01 NETWORK LOCKDOWN.[/color]")

	input.editable = false


func enable_suspicion() -> void:
	AITrace.enabled = true


func _add_suspicion(amount: int) -> void:
	AITrace.add_trace(amount, "manual_hack")


func _focus_terminal_input() -> void:
	if not is_instance_valid(input):
		return

	if dialogue_running:
		return

	if AITrace.is_locked_down():
		input.editable = false
		return

	input.editable = true
	input.focus_mode = Control.FOCUS_ALL
	input.mouse_filter = Control.MOUSE_FILTER_STOP
	input.grab_focus()


func focus_input() -> void:
	_focus_terminal_input()


func _build_ui() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color.BLACK
	add_theme_stylebox_override("panel", bg)

	var font := UIFont.mono()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)

	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(vbox)

	output = RichTextLabel.new()
	output.bbcode_enabled = true
	output.scroll_following = true
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.mouse_filter = Control.MOUSE_FILTER_IGNORE
	output.add_theme_font_override("normal_font", font)
	output.add_theme_font_size_override("normal_font_size", UIFont.px(18))
	output.add_theme_color_override("default_color", GREEN)
	vbox.add_child(output)

	crack_label = Label.new()
	crack_label.add_theme_font_override("font", font)
	crack_label.add_theme_font_size_override("font_size", UIFont.px(22))
	crack_label.custom_minimum_size = Vector2(0, 260)
	crack_label.add_theme_color_override("font_color", GREEN)
	crack_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crack_label.visible = false
	vbox.add_child(crack_label)

	input = LineEdit.new()
	input.placeholder_text = "> enter command"
	input.editable = true
	input.focus_mode = Control.FOCUS_ALL
	input.mouse_filter = Control.MOUSE_FILTER_STOP
	input.custom_minimum_size = Vector2(0, 52)

	var input_bg := StyleBoxFlat.new()
	input_bg.bg_color = Color(0.05, 0.05, 0.05)
	input_bg.content_margin_left = 10
	input_bg.content_margin_right = 10

	var input_focus := StyleBoxFlat.new()
	input_focus.bg_color = Color(0.05, 0.05, 0.05)
	input_focus.border_color = GREEN
	input_focus.set_border_width_all(2)
	input_focus.content_margin_left = 10
	input_focus.content_margin_right = 10

	input.add_theme_stylebox_override("normal", input_bg)
	input.add_theme_stylebox_override("focus", input_focus)
	input.add_theme_stylebox_override("hover", input_bg)

	input.add_theme_font_override("font", font)
	input.add_theme_font_size_override("font_size", UIFont.px(28))
	input.add_theme_color_override("font_color", GREEN)
	input.add_theme_color_override("font_placeholder_color", Color(0.2, 0.55, 0.25))
	input.add_theme_color_override("caret_color", GREEN)
	input.add_theme_color_override("selection_color", Color(0.1, 0.35, 0.15))

	vbox.add_child(input)

	close_button = Button.new()
	close_button.text = "Close"
	vbox.add_child(close_button)


func _on_input_submitted(text: String) -> void:
	var line := text.strip_edges()
	input.clear()

	if line.is_empty():
		_focus_terminal_input()
		return

	var parts := line.split(" ", false)
	var cmd := parts[0].to_lower()
	var args := parts.slice(1)

	if dialogue_running:
		return

	if AITrace.is_locked_down():
		_print_line("[color=red]NETWORK LOCKDOWN. Access denied.[/color]")
		return

	if crack_active:
		_check_crack_input(line)
		_focus_terminal_input()
		return

	_print_line("> " + line)

	if not allowed_commands.is_empty() and not allowed_commands.has(cmd):
		_print_line("[color=red]Command not available.[/color]")
		_focus_terminal_input()
		return

	if commands.has(cmd):
		commands[cmd].call(args)
		Messenger.event("cmd:" + cmd)
	else:
		_print_line("[color=red]Unknown command: %s[/color]" % cmd)

	_focus_terminal_input()


func _print_line(text: String) -> void:
	output.append_text(text + "\n")


func _cmd_help(_args: PackedStringArray) -> void:
	_print_line("Available: " + ", ".join(PackedStringArray(commands.keys())))


func _cmd_clear(_args: PackedStringArray) -> void:
	output.clear()


func _cmd_echo(args: PackedStringArray) -> void:
	_print_line(" ".join(args))


func _cmd_exit(_args: PackedStringArray) -> void:
	closed.emit()


func _cmd_ports(_args: PackedStringArray) -> void:
	_print_line("[color=green]+------+----------------------+[/color]")
	_print_line("[color=green]| PORT | NAME                 |[/color]")
	_print_line("[color=green]+------+----------------------+[/color]")

	var hosts := HostNet.get_hosts()

	for i in range(hosts.size()):
		var host: String = hosts[i]

		if HostNet.get_stage(host) == HostData.Stage.UNKNOWN and not HostNet.is_reachable(host):
			continue

		var port_id := "%02d" % (i + 1)
		var pad := " ".repeat(maxi(0, 20 - host.length()))

		_print_line("[color=green]| %s   | %s%s |[/color]" % [
			port_id,
			host,
			pad
		])

	_print_line("[color=green]+------+----------------------+[/color]")


func _cmd_connect(args: PackedStringArray) -> void:
	if args.size() != 1:
		_print_line("Usage: connect [address]")
		return

	var address := args[0].to_upper()

	if not district_connected:
		if address == DISTRICT_ADDRESS:
			district_connected = true
			current_device_id = HostNet.start_host

			_print_line("[color=green]Connecting to %s...[/color]" % DISTRICT_NAME)
			_print_line("[color=green]Connection established.[/color]")
			return

		var known := false

		for host in HostNet.get_hosts():
			if HostNet.get_address(host) == address:
				known = true
				break

		if not known:
			_print_line("[color=red]Not connected to district network.[/color]")
			return

		district_connected = true
		_print_line("[color=green]Connecting to %s...[/color]" % DISTRICT_NAME)

	var target := ""

	for host in HostNet.get_hosts():
		if HostNet.get_address(host) == address:
			target = host
			break

	if target.is_empty():
		_print_line("[color=red]Unknown device address.[/color]")
		return

	if HostNet.get_stage(target) == HostData.Stage.DESTROYED:
		_print_line("[color=red]Host destroyed.[/color]")
		return

	if HostNet.get_stage(target) == HostData.Stage.CRACKED:
		_print_line("[color=yellow]Device already compromised.[/color]")
		return

	if not HostNet.is_reachable(target):
		_print_line("[color=red]Connection denied.[/color]")
		_print_line("No valid network route.")
		return

	if AIFocus.is_sealed(target):
		_print_line("[color=red]Host sealed by AI. Try again later.[/color]")
		return

	current_device_id = target

	_print_line("[color=green]Connection established.[/color]")
	_print_line("DEVICE: " + HostNet.get_host_name(target))
	_print_line("ADDRESS: " + address)
	_print_line("PROTECTION: " + str(HostNet.get_protection(target)))
	_print_line("")
	_print_line("Use 'hack' to begin intrusion.")


func _cmd_scan(_args: PackedStringArray) -> void:
	if not district_connected:
		_print_line("[color=red]Not connected to any network.[/color]")
		return

	_print_line("[color=green]SCANNING NETWORK...[/color]")
	_print_line("")

	for host in HostNet.get_hosts():
		var stage := HostNet.get_stage(host)

		if stage == HostData.Stage.UNKNOWN and not HostNet.is_reachable(host):
			continue

		var status := "LOCKED"
		var status_color := "red"

		match stage:
			HostData.Stage.CRACKED:
				status = "COMPROMISED"
				status_color = "green"

			HostData.Stage.CONNECTED:
				status = "CONNECTED"
				status_color = "yellow"

			HostData.Stage.DESTROYED:
				status = "DESTROYED"
				status_color = "gray"

			HostData.Stage.UNKNOWN:
				if HostNet.is_reachable(host):
					status = "AVAILABLE"
					status_color = "yellow"

		_print_line("%s | %s | SEC: %d | [color=%s]%s[/color]" % [
			host,
			HostNet.get_address(host),
			HostNet.get_protection(host),
			status_color,
			status
		])

	_print_line("")
	_print_line("[color=green]SCAN COMPLETED.[/color]")


func _cmd_map(_args: PackedStringArray) -> void:
	if not district_connected:
		_print_line("[color=red]Not connected to district network.[/color]")
		return

	_print_line("[color=green]%s[/color]" % HostNet.district_name)
	_print_line("Network map is available in the MAP app on the desktop.")


func _cmd_hack(_args: PackedStringArray) -> void:
	if current_device_id.is_empty():
		_print_line("[color=red]No device connected.[/color]")
		return

	if AIFocus.is_sealed(current_device_id):
		_print_line("[color=red]Host sealed by AI. Try again later.[/color]")
		return

	var stage := HostNet.get_stage(current_device_id)

	if stage == HostData.Stage.DESTROYED:
		_print_line("[color=red]Host destroyed.[/color]")
		return

	if stage == HostData.Stage.CRACKED:
		_print_line("[color=yellow]Device already compromised.[/color]")
		return

	if crack_active:
		return

	_start_crack(current_device_id)


func _start_crack(device_id: String) -> void:
	if not HostNet.exists(device_id):
		return

	if not HostNet.is_reachable(device_id):
		_print_line("[color=red]No valid network route.[/color]")
		return

	var protection := HostNet.get_protection(device_id)

	crack_active = true
	crack_cancel = false
	crack_label.visible = true

	_print_line("")
	_print_line("breach %s" % device_id)

	var passed := true

	if HostNet.get_stage(device_id) == HostData.Stage.UNKNOWN:
		passed = await _run_stage("FIREWALL", protection, false, protection)

		if passed and not crack_cancel and not AITrace.is_locked_down():
			HostNet.apply(device_id, HostData.Action.CONNECT)
			AITrace.register_operation(device_id, HostData.Action.CONNECT, false)
		elif not passed:
			AITrace.register_operation(device_id, HostData.Action.CONNECT, true)

	if (
		passed
		and not crack_cancel
		and not AITrace.is_locked_down()
		and HostNet.get_stage(device_id) == HostData.Stage.CONNECTED
	):
		passed = await _run_stage("DECRYPT", 1, false, protection)

		if passed and not crack_cancel and not AITrace.is_locked_down():
			HostNet.apply(device_id, HostData.Action.CRACK)
			AITrace.register_operation(device_id, HostData.Action.CRACK, false)
		elif not passed:
			AITrace.register_operation(device_id, HostData.Action.CRACK, true)

	crack_label.visible = false
	crack_active = false
	crack_target = ""

	if crack_cancel:
		crack_cancel = false
		_print_line("[color=red]connection lost[/color]")
		_focus_terminal_input()
		return

	if HostNet.get_stage(device_id) == HostData.Stage.CRACKED:
		_print_line("root access acquired")
		_print_line("")
		Messenger.event("hacked:" + device_id)

	_focus_terminal_input()


func _cmd_destroy(_args: PackedStringArray) -> void:
	if current_device_id.is_empty():
		_print_line("[color=red]No device connected.[/color]")
		return

	var host := current_device_id
	var error := HostNet.check(host, HostData.Action.DESTROY)

	if error != "":
		_print_line("[color=red]%s[/color]" % error)
		return

	HostNet.apply(host, HostData.Action.DESTROY)
	current_device_id = ""

	_print_line("[color=red]%s destroyed.[/color]" % host)
	_print_line("AI CONTROL %d%%" % GameState.ai_control)


func _cmd_ls(_args: PackedStringArray) -> void:
	if fs == null:
		_print_line("[color=red]VFS is not available.[/color]")
		return

	var node = fs.get_fs_node(current_path)

	if node == null:
		_print_line("[color=red]Path not found[/color]")
		return

	for c in node.children:
		var suffix := "/" if not c.is_file else ""
		var color := "cyan" if c.is_file else "green"

		_print_line("[color=%s]%s%s[/color]" % [color, c.name, suffix])


func _cmd_cd(args: PackedStringArray) -> void:
	if fs == null:
		_print_line("[color=red]VFS is not available.[/color]")
		return

	if args.size() != 1:
		_print_line("Usage: cd <path>")
		return

	var target: String = args[0]
	var new_path := current_path

	if target == "..":
		var parts := current_path.split("/", false)

		if not parts.is_empty():
			parts.remove_at(parts.size() - 1)

		new_path = "/" + "/".join(parts)

	elif target.begins_with("/"):
		new_path = target

	else:
		new_path = current_path.trim_suffix("/") + "/" + target

	var node = fs.get_fs_node(new_path)

	if node == null or node.is_file:
		_print_line("[color=red]Directory not found[/color]")
		return

	current_path = new_path
	_print_line("[color=green]%s[/color]" % current_path)


func _cmd_cat(args: PackedStringArray) -> void:
	if fs == null:
		_print_line("[color=red]VFS is not available.[/color]")
		return

	if args.size() != 1:
		_print_line("Usage: cat <file>")
		return

	var node = fs.get_fs_node(current_path.trim_suffix("/") + "/" + args[0])

	if node == null or not node.is_file:
		_print_line("[color=red]File not found[/color]")
		return

	for line in node.content.split("\n"):
		_print_line(line)


func _cmd_pwd(_args: PackedStringArray) -> void:
	_print_line(current_path)


func _run_stage(
	title: String,
	count: int,
	reversed: bool,
	protection: int
) -> bool:
	if count <= 0:
		return true

	var length := clampi(CODE_LEN_BASE + protection, CODE_LEN_MIN, CODE_LEN_MAX)
	var window := maxf(CRACK_TIME_BASE - protection * CRACK_TIME_PER_PROT, CRACK_TIME_MIN)

	if reversed:
		window += 2.5

	var frame := "<<< %s >>>" if reversed else ">>> %s <<<"

	crack_words_left = count

	while (
		crack_words_left > 0
		and not AITrace.is_locked_down()
		and not crack_cancel
	):
		var flicker := randf_range(CRACK_PAUSE_MIN, CRACK_PAUSE_MAX)

		while flicker > 0.0 and not crack_cancel:
			_render_stream(_header(title, count), "")
			await get_tree().create_timer(STREAM_TICK).timeout
			flicker -= STREAM_TICK

		if crack_cancel or AITrace.is_locked_down():
			break

		var shown := _random_string(CODE_CHARS, length)
		crack_target = _reverse(shown) if reversed else shown

		var left := window

		while (
			left > 0.0
			and crack_target != ""
			and not crack_cancel
			and not AITrace.is_locked_down()
		):
			_render_stream(
				_header(title, count) + ("  %.1fs" % left),
				frame % shown
			)

			await get_tree().create_timer(STREAM_TICK).timeout
			left -= STREAM_TICK

		if crack_target != "" and not crack_cancel:
			crack_target = ""
			_add_suspicion(5)
			await _flash_red()

	if crack_words_left == 0 and not AITrace.is_locked_down():
		var dots := ".".repeat(14 - title.length())
		_print_line("  %s %s ok" % [title.to_lower(), dots])
		return true

	return false


func _header(title: String, count: int) -> String:
	var done := float(count - crack_words_left) / count
	var text := "%s %s" % [title, _progress_bar(done, 16)]
	text += "  TRACE %d%%" % AITrace.get_value()
	return text


func _flash_red() -> void:
	crack_label.add_theme_color_override("font_color", Color.RED)
	await get_tree().create_timer(0.15).timeout
	crack_label.add_theme_color_override("font_color", GREEN)


func _render_stream(header: String, code_line: String) -> void:
	var rows := PackedStringArray()

	for i in STREAM_ROWS:
		rows.append(_random_string(NOISE_CHARS, 32))

	if code_line != "":
		rows[3] = code_line

	crack_label.text = header + "\n" + "\n".join(rows)


func _progress_bar(ratio: float, width: int) -> String:
	var filled := int(ratio * width)
	return "[" + "#".repeat(filled) + "-".repeat(width - filled) + "]"


func _reverse(s: String) -> String:
	var result := ""

	for i in range(s.length() - 1, -1, -1):
		result += s[i]

	return result


func _check_crack_input(text: String) -> void:
	if crack_target == "":
		return

	if text.to_upper() == crack_target:
		crack_words_left -= 1
		crack_target = ""
	else:
		_add_suspicion(3)
		_flash_red()


func _random_string(chars: String, length: int) -> String:
	var result := ""

	for i in length:
		result += chars[randi() % chars.length()]

	return result


func _cmd_dump(args: PackedStringArray) -> void:
	if args.is_empty() or args.size() > 2:
		_print_line("Usage: dump <host> [file]")
		return

	var host_id := args[0].to_upper()

	if not HostNet.exists(host_id):
		_print_line("[color=red]Unknown host.[/color]")
		return

	if HostNet.get_stage(host_id) != HostData.Stage.CRACKED:
		_print_line("[color=red]Access denied.[/color]")
		return

	var files := HostNet.get_known_files(host_id)

	if files.is_empty():
		_print_line("No data.")
		return

	if args.size() == 1:
		for fname in files:
			_print_line("  " + str(fname))

		Messenger.event("dump:" + host_id)
		return

	var file_key := args[1].to_lower()

	if not files.has(file_key):
		_print_line("[color=red]File not found.[/color]")
		return

	var file_text := str(files[file_key])

	for line in file_text.split("\n"):
		_print_line(line.replace("[", "[lb]"))

	Messenger.event("dump:" + host_id)


func _cmd_team(_args: PackedStringArray) -> void:
	_print_line("TEAM %d/%d" % [
		GameState.team_count(),
		GameState.MAX_TEAM
	])

	for i in GameState.MAX_TEAM:
		var r: Recruit = GameState.team[i]

		if r == null:
			_print_line("  %d. ---" % (i + 1))
			continue

		var tags := PackedStringArray()

		for t in r.traits:
			tags.append(r.trait_name(t))

		_print_line("  %d. %-8s CRY:%d ENC:%d REC:%d HYG:%d  %s" % [
			i + 1,
			r.display_name,
			r.get_stat("crypto"),
			r.get_stat("encryption"),
			r.get_stat("recon"),
			r.get_stat("hygiene"),
			", ".join(tags)
		])


func start_kent_task(lines: Array[String], command: String) -> void:
	allowed_commands = [command.to_lower()]
	dialogue_running = true
	input.editable = false

	_send_kent_task(lines)


func _send_kent_task(lines: Array[String]) -> void:
	await Messenger.send_lines("KENT", lines)

	dialogue_running = false
	allowed_commands.clear()

	input.editable = not AITrace.is_locked_down()
	_focus_terminal_input()
