extends Node

signal message_added(contact: String, msg: Dictionary)
signal choices_changed(contact: String)
signal unread_changed
signal event_fired(event_name: String)
signal choice_made(contact: String)
signal contact_status_changed(contact: String)

const TYPING_DELAY := 3.5

const PERSISTENT_EVENT_PREFIXES := [
	"hacked:",
	"recruited:",
	"dump:",
	"order_complete:",
	"ai_focus_resolved"
]

const TUTORIAL_RECRUITS := ["orlov", "brandt"]
const TUTORIAL_STAT := 3

var history: Dictionary = {}
var unread: Dictionary = {}
var pending_choices: Dictionary = {}

var open_contact := ""

var intro_done := false
var tutorial_started := false
var tutorial_complete := false

var running_scripts: Dictionary = {}

var script_tokens: Dictionary = {}

var started_chats: Dictionary = {}

var contact_names: Dictionary = {}

var skip_requested: Dictionary = {}

var seen_events: Dictionary = {}

var offline_contacts: Dictionary = {}

var _sent_files: Dictionary = {}


func _ready() -> void:
	print("[Messenger] Ready.")

	call_deferred("_connect_team")
	call_deferred("_connect_orders")


func _connect_team() -> void:
	print("[Messenger] Connecting to GameState...")

	if not GameState.recruit_added.is_connected(_on_recruit_added):
		GameState.recruit_added.connect(_on_recruit_added)

	print("[Messenger] Existing team count: ", GameState.team_count())

	for recruit in GameState.team:
		if recruit != null:
			print("[Messenger] Existing recruit: ", recruit.id)


func _connect_orders() -> void:
	print("[Messenger] Connecting to Orders...")

	if not Orders.order_finished.is_connected(_on_order_finished):
		Orders.order_finished.connect(_on_order_finished)

	print("[Messenger] Orders connected.")


func _on_recruit_added(recruit: Recruit, _slot: int) -> void:
	if recruit == null:
		push_error("[Messenger] Received NULL recruit!")
		return

	var contact := recruit.id.to_upper()

	if contact.is_empty():
		push_error("[Messenger] Recruit has empty ID!")
		return

	if started_chats.has(contact):
		return

	started_chats[contact] = true
	contact_names[contact] = recruit.display_name.to_upper()

	print("[Messenger] Creating chat for: ", contact)

	var steps: Array = RecruitChats.script_for(recruit)

	if steps.is_empty():
		print("[Messenger] Empty chat script: ", contact)
		return

	run(contact, steps)


func event(event_name: String) -> void:
	if _is_persistent(event_name):
		seen_events[event_name] = true

	if event_name.begins_with("join:"):
		_join_story(event_name.trim_prefix("join:"))

	if event_name == "tutorial_complete":
		tutorial_complete = true
		seen_events[event_name] = true

	event_fired.emit(event_name)


func _join_story(key: String) -> void:
	if not RecruitFactory.STORY.has(key) or GameState.has_recruit(key):
		return

	if GameState.add_recruit(RecruitFactory.story(key)) != -1:
		event("recruited:" + key)


func has_seen(event_name: String) -> bool:
	return seen_events.has(event_name)


func clear_seen_events() -> void:
	seen_events.clear()
	_sent_files.clear()
	offline_contacts.clear()


func _is_persistent(event_name: String) -> bool:
	for prefix in PERSISTENT_EVENT_PREFIXES:
		if event_name.begins_with(prefix):
			return true

	return false


func skip_dialogue(contact: String = "ELLIOT") -> void:
	skip_requested[contact] = true


func _wait_typing(contact: String, delay: float = TYPING_DELAY) -> bool:
	var elapsed := 0.0

	while elapsed < delay:
		if skip_requested.get(contact, false):
			return false

		await get_tree().process_frame
		elapsed += get_process_delta_time()

	return not skip_requested.get(contact, false)


func start_tutorial() -> void:
	if tutorial_started:
		return

	tutorial_started = true
	intro_done = true

	print("[Messenger] Starting Elliot tutorial.")

	run("ELLIOT", TutorialScript.ELLIOT)


func skip_tutorial(reset_team: bool = true, open_hosts: bool = true) -> void:
	print("[Messenger] Skipping tutorial.")

	script_tokens["ELLIOT"] = int(script_tokens.get("ELLIOT", 0)) + 1
	running_scripts.erase("ELLIOT")
	skip_requested.erase("ELLIOT")

	pending_choices.erase("ELLIOT")
	choices_changed.emit("ELLIOT")
	choice_made.emit("ELLIOT")
	event_fired.emit("tutorial_skipped")

	tutorial_started = true
	intro_done = true

	if reset_team:
		for r in GameState.team.duplicate():
			if r != null and not (r.id in TUTORIAL_RECRUITS):
				Orders.cancel_for(r)
				GameState.remove_recruit(r.id)

	for rid in TUTORIAL_RECRUITS:
		var contact: String = rid.to_upper()

		started_chats[contact] = true
		contact_names[contact] = contact

		seen_events["recruited:" + rid] = true

		if GameState.has_recruit(rid):
			continue

		var r := Recruit.new()
		r.id = rid
		r.display_name = rid.capitalize()
		for key in Recruit.STAT_KEYS:
			r.stats[key] = TUTORIAL_STAT

		if GameState.add_recruit(r) == -1:
			push_warning("[Messenger] Could not add recruit (team full?): " + rid)
			continue

		if not history.has(contact):
			_add(contact, contact, RecruitChats.GREETINGS.pick_random())

	if open_hosts:
		for host in HostNet.get_hosts():
			if HostNet.get_stage(host) == HostData.Stage.UNKNOWN:
				HostNet.apply(host, HostData.Action.CONNECT)
			if HostNet.get_stage(host) == HostData.Stage.CONNECTED:
				HostNet.apply(host, HostData.Action.CRACK)
			seen_events["hacked:" + host] = true
	else:
		HostNet.reset()
		for host in HostNet.get_hosts():
			seen_events.erase("hacked:" + host)

	AITrace.reset()

	event("tutorial_complete")

	print("[Messenger] Tutorial skipped.")


func _alive(contact: String, token: int) -> bool:
	return int(script_tokens.get(contact, 0)) == token


func run(contact: String, steps: Array) -> void:
	if contact.is_empty():
		push_error("[Messenger] Empty contact!")
		return

	if steps.is_empty():
		return

	if running_scripts.get(contact, false):
		print("[Messenger] Script already running: ", contact)
		return

	running_scripts[contact] = true

	var token: int = int(script_tokens.get(contact, 0))

	var skipping := false

	for step in steps:

		if step.has("say"):

			if skip_requested.get(contact, false):
				skip_requested.erase(contact)
				skipping = true

			if skipping:
				continue

			var step_delay: float = float(step.get("delay", TYPING_DELAY))
			var completed := await _wait_typing(contact, step_delay)

			if not _alive(contact, token):
				return

			if not completed:
				skip_requested.erase(contact)
				skipping = true
				continue

			_add(contact, contact, str(step["say"]))

		elif step.has("wait"):
			skipping = false
			skip_requested.erase(contact)

			var expected_event: String = str(step["wait"])

			if has_seen(expected_event):
				continue

			while true:
				var received_event: String = await event_fired

				if not _alive(contact, token):
					return

				if received_event == expected_event:
					break

		elif step.has("run"):
			var chat_key: String = str(step["run"])

			if TutorialScript.CHATS.has(chat_key):
				run(chat_key, TutorialScript.CHATS[chat_key])
			else:
				push_error("Unknown chat script: " + chat_key)

		elif step.has("ask"):
			if skipping:
				pending_choices.erase(contact)
				skipping = false
				continue

			pending_choices[contact] = step["ask"]
			choices_changed.emit(contact)

			while true:
				var answered_contact: String = await choice_made

				if not _alive(contact, token):
					return

				if answered_contact == contact:
					break

		elif step.has("emit"):
			event(str(step["emit"]))

		elif step.has("offline"):
			offline_contacts[contact] = true
			_add(contact, "SYSTEM", "%s went offline." % contact)
			contact_status_changed.emit(contact)

	running_scripts.erase(contact)

	print("[Messenger] Script finished: ", contact)


func pick(contact: String, text: String) -> void:
	if not pending_choices.has(contact):
		return

	var choices: Array = pending_choices[contact]

	if not choices.has(text):
		return

	pending_choices.erase(contact)

	_add(contact, "YOU", text)

	choices_changed.emit(contact)
	choice_made.emit(contact)


func get_recruit(recruit_id: String) -> Recruit:
	var wanted := recruit_id.to_lower()

	for recruit in GameState.team:
		if recruit != null and recruit.id.to_lower() == wanted:
			return recruit

	return null


func issue_recruit_order(
	recruit_id: String,
	host: String,
	action: int
) -> String:

	var recruit := get_recruit(recruit_id)

	if recruit == null:
		return "recruit not found"

	if not HostData.ACTION_NAME.has(action):
		return "unknown action"

	if AIFocus.is_hidden(recruit):
		return "recruit is hiding"

	if AIFocus.is_sealed(host):
		return "host sealed by AI"

	var error := Orders.issue(recruit, host, action)

	if error != "":
		return error

	var contact := recruit.id.to_upper()
	var action_name: String = HostData.ACTION_NAME[action]

	_add(
		contact,
		"YOU",
		"ORDER ASSIGNED: %s -> %s" % [
			action_name.to_upper(),
			host
		]
	)

	print("[Messenger] Order issued: ", contact, " -> ", host)

	return ""


func _on_order_finished(order, success: bool) -> void:
	if order == null or order.recruit == null:
		return

	var contact: String = order.recruit.id.to_upper()
	var host: String = order.host

	var action_name: String = HostData.ACTION_NAME.get(
		order.action,
		"unknown"
	)

	if success:
		_add(
			contact,
			contact,
			"Operation complete: %s on %s." % [
				action_name.to_upper(),
				host
			]
		)

		if order.action == HostData.Action.FILES:
			_send_host_files(contact, host)

		if order.action == HostData.Action.RECRUIT:
			var joined: Recruit = HostNet.recruit_at(host)
			if joined != null:
				event("recruited:" + joined.id)

		if order.action == HostData.Action.CRACK:
			event("hacked:" + host)

		event("order_complete:%s:%s" % [contact, host])

	else:
		_add(
			contact,
			contact,
			"Operation failed: %s on %s. Something went wrong." % [
				action_name.to_upper(),
				host
			]
		)

		event("order_failed:%s:%s" % [contact, host])


func _send_host_files(contact: String, host: String) -> void:
	var files: Dictionary = HostNet.get_known_files(host)

	if not _sent_files.has(host):
		_sent_files[host] = {}

	var fresh := {}

	for filename in files:
		if not _sent_files[host].has(filename):
			fresh[filename] = files[filename]

	if fresh.is_empty():
		_add(contact, contact, "Nothing new on %s." % host)
		event("dump:%s" % host)
		return

	_add(
		contact,
		contact,
		"Files retrieved from %s:" % host
	)

	for filename in fresh:
		_sent_files[host][filename] = true

		_add(
			contact,
			contact,
			"--- %s ---\n%s" % [
				filename,
				str(fresh[filename])
			]
		)

	event("dump:%s" % host)


func delete_chat(contact: String) -> void:
	history.erase(contact)
	unread.erase(contact)
	pending_choices.erase(contact)

	if open_contact == contact:
		open_contact = ""

	unread_changed.emit()


func mark_read(contact: String) -> void:
	unread[contact] = 0
	unread_changed.emit()


func total_unread() -> int:
	var total := 0

	for value in unread.values():
		total += int(value)

	return total


func _add(contact: String, from: String, text: String) -> void:
	if not history.has(contact):
		history[contact] = []

	var msg := {
		"from": from,
		"text": text
	}

	history[contact].append(msg)

	if from != "YOU" and open_contact != contact:
		unread[contact] = unread.get(contact, 0) + 1
		unread_changed.emit()

	message_added.emit(contact, msg)


func send_as(contact: String, text: String) -> void:
	var key := contact.to_upper()
	_add(key, key, text)


func send_lines(contact: String, lines: Array[String]) -> void:
	for line in lines:
		var completed := await _wait_typing(contact)

		if not completed:
			skip_requested.erase(contact)
			break

		_add(contact, contact, line)
