extends Node

signal stage_changed(host: String, stage: int)
signal files_read(host: String, files: Dictionary)
signal host_destroyed(host: String)
signal host_recruited(host: String, recruit: Recruit)

var _hosts: Dictionary = {}
var start_host := ""
var district_name := "SECTOR-01"
var exit_host := ""
var control_floor := 0

var _stage: Dictionary = {}
var _bonus: Dictionary = {}
var _revealed: Dictionary = {}
var _host_recruit: Dictionary = {}
var _recruited: Dictionary = {}
var _staff_text: Dictionary = {}


func _ready() -> void:
	load_district(HostData.HOSTS, HostData.START_HOST, "SECTOR-01")


func load_district(
	hosts: Dictionary,
	start: String,
	title: String = "",
	exit_node: String = "",
	floor_value: int = 0
) -> void:
	_hosts = hosts
	start_host = start
	exit_host = exit_node
	control_floor = floor_value

	if title != "":
		district_name = title

	reset()


func reset() -> void:
	_stage.clear()
	_bonus.clear()
	_revealed.clear()
	_host_recruit.clear()
	_recruited.clear()
	_staff_text.clear()

	for host in _hosts:
		var data: Dictionary = _hosts[host]
		_stage[host] = HostData.Stage.UNKNOWN

		var person: Recruit = null

		if _roll_recruit(data):
			person = RecruitFactory.random_recruit()
			_host_recruit[host] = person

		if data.has("recruit") and data.get("files", {}).has("staff.txt"):
			_staff_text[host] = StaffGen.build(str(data.get("name", host)), person)

	_stage[start_host] = HostData.Stage.CRACKED


func _roll_recruit(data: Dictionary) -> bool:
	match str(data.get("recruit", "none")):
		"sure":
			return true
		"maybe":
			return randf() < float(data.get("recruit_chance", 0.4))
	return false


func exists(host: String) -> bool:
	return _hosts.has(host)


func get_hosts() -> Array[String]:
	var result: Array[String] = []

	for host in _hosts:
		result.append(host)

	return result


func get_host_name(host: String) -> String:
	if not exists(host):
		return ""

	return str(_hosts[host].get("name", host))


func get_address(host: String) -> String:
	if not exists(host):
		return ""

	return str(_hosts[host].get("address", ""))


func get_protection(host: String) -> int:
	if not exists(host):
		return 0

	var base := int(_hosts[host].get("protection", 0))
	return mini(base + int(_bonus.get(host, 0)), HostData.MAX_PROTECTION)


func get_files(host: String) -> Dictionary:
	if not exists(host):
		return {}

	var base: Dictionary = _hosts[host].get("files", {})

	if _staff_text.has(host):
		var copy := base.duplicate()
		copy["staff.txt"] = _staff_text[host]
		return copy

	return base


func get_known_files(host: String) -> Dictionary:
	if not exists(host):
		return {}

	var all := get_files(host)
	var chances: Dictionary = _hosts[host].get("file_chance", {})
	var revealed: Dictionary = _revealed.get(host, {})
	var result := {}

	for fname in all:
		if not chances.has(fname) or revealed.has(fname):
			result[fname] = all[fname]

	return result


func staff_known(host: String) -> bool:
	return get_known_files(host).has("staff.txt")


func get_ai_damage(host: String) -> int:
	if not exists(host):
		return 0

	return int(_hosts[host].get("ai_damage", 0))


func is_danger(host: String) -> bool:
	return exists(host) and bool(_hosts[host].get("danger", false))


func is_core(host: String) -> bool:
	return exists(host) and bool(_hosts[host].get("core", false))


func _would_cut_exit(host: String) -> bool:
	var seen := {}
	seen[start_host] = true
	var queue: Array[String] = [start_host]

	while not queue.is_empty():
		var current: String = queue.pop_front()

		for n in neighbors(current):
			if seen.has(n) or n == host:
				continue

			if get_stage(n) == HostData.Stage.DESTROYED:
				continue

			seen[n] = true
			queue.append(n)

	return not seen.has(exit_host)


func has_recruit(host: String) -> bool:
	return _host_recruit.has(host)


func recruit_available(host: String) -> bool:
	return _host_recruit.has(host) and not _recruited.has(host)


func recruit_at(host: String) -> Recruit:
	return _host_recruit.get(host, null)


func destroyed_count() -> int:
	var n := 0

	for host in _stage:
		if int(_stage[host]) == HostData.Stage.DESTROYED:
			n += 1

	return n


func get_stage(host: String) -> int:
	return int(_stage.get(host, HostData.Stage.UNKNOWN))


func neighbors(host: String) -> Array[String]:
	var result: Array[String] = []

	if not exists(host):
		return result

	for linked in _hosts[host].get("links", []):
		if linked not in result:
			result.append(linked)

	for other in _hosts:
		if host in _hosts[other].get("links", []):
			if other not in result:
				result.append(other)

	return result


func is_reachable(host: String) -> bool:
	if not exists(host):
		return false

	if host == start_host:
		return true

	for neighbor in neighbors(host):
		if get_stage(neighbor) == HostData.Stage.CRACKED:
			return true

	return false


func check(host: String, action: int) -> String:
	if not exists(host):
		return "unknown host"

	var stage := get_stage(host)

	if stage == HostData.Stage.DESTROYED:
		return "host destroyed"

	if not is_reachable(host):
		return "host is unreachable"

	match action:
		HostData.Action.CONNECT:
			if stage != HostData.Stage.UNKNOWN:
				return "host is already connected"

		HostData.Action.CRACK:
			if stage != HostData.Stage.CONNECTED:
				return "host must be connected first"

		HostData.Action.FILES:
			if stage != HostData.Stage.CRACKED:
				return "host is not compromised"

		HostData.Action.DESTROY:
			if stage != HostData.Stage.CRACKED:
				return "host is not compromised"
			if get_ai_damage(host) <= 0 or host == start_host:
				return "host cannot be destroyed"
			if is_core(host) and GameState.ai_control > control_floor:
				return "AI core is shielded"
			if exit_host != "" and host != exit_host and _would_cut_exit(host):
				return "destroying it would cut the path to the AI"

		HostData.Action.RECRUIT:
			if stage != HostData.Stage.CRACKED:
				return "host is not compromised"
			if not staff_known(host):
				return "no staff data"
			if _recruited.has(host):
				return "already recruited"
			if not _host_recruit.has(host):
				return "no one to recruit here"
			if GameState.is_team_full():
				return "team is full"

		_:
			return "unknown operation"

	return ""


func apply(host: String, action: int, recon: int = 0) -> bool:
	if check(host, action) != "":
		return false

	match action:
		HostData.Action.CONNECT:
			_set_stage(host, HostData.Stage.CONNECTED)

		HostData.Action.CRACK:
			_set_stage(host, HostData.Stage.CRACKED)

		HostData.Action.FILES:
			_roll_files(host, recon)
			files_read.emit(host, get_known_files(host))

		HostData.Action.DESTROY:
			_destroy(host)

		HostData.Action.RECRUIT:
			var person: Recruit = _host_recruit[host]

			if GameState.add_recruit(person) == -1:
				return false

			_recruited[host] = true
			host_recruited.emit(host, person)

		_:
			return false

	return true


func _roll_files(host: String, recon: int) -> void:
	var chances: Dictionary = _hosts[host].get("file_chance", {})

	if not _revealed.has(host):
		_revealed[host] = {}

	for fname in chances:
		if _revealed[host].has(fname):
			continue

		var chance := clampf(
			float(chances[fname]) + HostData.FILE_RECON_BONUS * recon,
			0.0,
			HostData.FILE_CHANCE_MAX
		)

		if randf() < chance:
			_revealed[host][fname] = true


func _destroy(host: String) -> void:
	var damage := get_ai_damage(host)

	for n in neighbors(host):
		var s := get_stage(n)
		if s == HostData.Stage.UNKNOWN or s == HostData.Stage.CONNECTED:
			_bonus[n] = int(_bonus.get(n, 0)) + 1

	_set_stage(host, HostData.Stage.DESTROYED)
	host_destroyed.emit(host)

	GameState.damage_ai(damage, 0 if is_core(host) else control_floor)

	AITrace.add_trace(HostData.DESTROY_TRACE, "destroy")

	AIFocus.punish_destroy()


func _set_stage(host: String, stage: int) -> void:
	if not exists(host):
		return

	if get_stage(host) == stage:
		return

	_stage[host] = stage
	stage_changed.emit(host, stage)
