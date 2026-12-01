extends Node

signal recruit_added(recruit: Recruit, slot: int)
signal recruit_removed(recruit: Recruit, slot: int)
signal team_bar_unlocked
signal in_computer_changed(value: bool)
signal ai_control_changed(value: int)
signal ai_defeated
signal sector_cleared(title: String)
signal game_lost(reason: String)

const MAX_TEAM := 5
const LAST_SECTOR := 3

const AI_CONTROL_MAX := 100

const PASSIVE_EVERY := 20.0
const PASSIVE_TRACE := 1

var team: Array[Recruit] = []
var team_bar_enabled := false
var ai_control := AI_CONTROL_MAX
var game_over := false
var current_sector := 1
var passive_every := PASSIVE_EVERY
var team_events: TeamEvents

var in_computer := false:
	set(v):
		in_computer = v
		in_computer_changed.emit(v)

var _passive_timer := 0.0


func _ready() -> void:
	team.resize(MAX_TEAM)

	team_events = TeamEvents.new()
	add_child(team_events)

	call_deferred("_connect_systems")


func _connect_systems() -> void:
	if not Messenger.event_fired.is_connected(_on_event):
		Messenger.event_fired.connect(_on_event)

	if not AIFocus.recruit_arrested.is_connected(_on_recruit_arrested):
		AIFocus.recruit_arrested.connect(_on_recruit_arrested)

	if AITrace.has_signal("lockdown_started"):
		if not AITrace.lockdown_started.is_connected(_on_lockdown):
			AITrace.lockdown_started.connect(_on_lockdown)
	else:
		push_warning("AITrace has no signal 'lockdown_started'. Check the AITrace autoload script.")


func _process(delta: float) -> void:
	if game_over or not Messenger.tutorial_complete or AITrace.is_locked_down():
		return

	_passive_timer += delta

	if _passive_timer >= passive_every:
		_passive_timer = 0.0
		AITrace.add_trace(PASSIVE_TRACE, "passive")


func _on_event(event_name: String) -> void:
	if event_name == "tutorial_complete":
		start_sector_02()


func start_sector_02() -> void:
	current_sector = 2
	_start_district(
		HostDataS02.HOSTS, HostDataS02.START, HostDataS02.NAME, HostDataS02.EXIT, {}
	)


func start_sector_03() -> void:
	current_sector = 3
	_start_district(
		HostDataS03.HOSTS, HostDataS03.START, HostDataS03.NAME, HostDataS03.EXIT,
		HostDataS03.MODS
	)


func restart_sector() -> void:
	match current_sector:
		3:
			start_sector_03()
		_:
			start_sector_02()

	if team_count() == 0:
		for key in ["orlov", "brandt"]:
			add_recruit(RecruitFactory.story(key))


func start_next_sector() -> void:
	if current_sector == 2:
		start_sector_03()


func _start_district(
	hosts: Dictionary,
	start: String,
	title: String,
	exit_node: String,
	mods: Dictionary
) -> void:
	Orders.cancel_all()

	HostNet.load_district(hosts, start, title, exit_node, int(mods.get("control_floor", 0)))

	passive_every = float(mods.get("passive_every", PASSIVE_EVERY))
	AIFocus.scan_interval = float(
		mods.get("scan_interval", AIFocus.SCAN_INTERVAL_DEFAULT)
	)

	team_events.set_pace(
		int(mods.get("events_min", 1)),
		int(mods.get("events_max", 3))
	)

	reset_ai_control()
	AITrace.reset()

	AIFocus.reset()

	if Messenger.tutorial_complete:
		AIFocus.enable()


func reset_ai_control() -> void:
	ai_control = AI_CONTROL_MAX
	game_over = false
	_passive_timer = 0.0
	ai_control_changed.emit(ai_control)


func damage_ai(amount: int, floor_value: int = 0) -> void:
	if game_over or ai_control <= 0 or amount <= 0:
		return

	ai_control = maxi(ai_control - amount, mini(ai_control, floor_value))
	ai_control_changed.emit(ai_control)

	if ai_control > 0:
		return

	if current_sector < LAST_SECTOR:
		sector_cleared.emit(HostNet.district_name)
	else:
		game_over = true
		ai_defeated.emit()


func _on_lockdown() -> void:
	if Messenger.tutorial_complete:
		_lose("trace")


func _on_recruit_arrested(_recruit) -> void:
	if Messenger.tutorial_complete and team_count() == 0:
		_lose("team")


func _lose(reason: String) -> void:
	if game_over:
		return

	game_over = true
	game_lost.emit(reason)


func unlock_team_bar() -> void:
	if team_bar_enabled:
		return

	team_bar_enabled = true
	team_bar_unlocked.emit()


func add_recruit(r: Recruit) -> int:
	if has_recruit(r.id):
		return -1

	for i in MAX_TEAM:
		if team[i] == null:
			team[i] = r

			unlock_team_bar()

			recruit_added.emit(r, i)
			return i

	return -1


func remove_recruit(id: String) -> void:
	for i in MAX_TEAM:
		if team[i] != null and team[i].id == id:
			var gone := team[i]
			team[i] = null
			recruit_removed.emit(gone, i)
			return


func has_recruit(id: String) -> bool:
	for r in team:
		if r != null and r.id == id:
			return true

	return false


func team_count() -> int:
	return team.filter(func(r): return r != null).size()


func is_team_full() -> bool:
	return team_count() >= MAX_TEAM
