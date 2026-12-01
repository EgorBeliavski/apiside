extends Node


signal focus_started(kind: String, target: String, seconds: float)
signal focus_resolved(kind: String, target: String, outcome: String)
signal recruit_arrested(recruit)




const SCAN_INTERVAL_DEFAULT := 30.0
const THRESHOLD := 15.0
const FOCUS_TIME_MAX := 60.0
const FOCUS_TIME_MIN := 25.0
const DEMO_TIME := 45.0
const HEAT_DECAY := 0.1

const HOST_HEAT_STAGE := 6.0
const HOST_HEAT_FILES := 3.0
const HOST_HEAT_FAIL := 12.0
const RECRUIT_HEAT_ORDER := 8.0
const RECRUIT_HEAT_FAIL := 18.0

const DESTROY_HEAT_RECRUIT := 12.0

const HYGIENE_RELIEF := 0.12

const LAY_LOW_TIME := 25.0
const SEAL_TIME := 60.0

const ARREST_BASE := 0.45
const ARREST_PER_HEAT := 0.01
const ARREST_HYGIENE_RELIEF := 0.04




var enabled := false
var scan_interval := SCAN_INTERVAL_DEFAULT   

var host_heat: Dictionary = {}
var recruit_heat: Dictionary = {}
var hidden: Dictionary = {}
var sealed: Dictionary = {}
var focus: Dictionary = {}

var _scan_timer := SCAN_INTERVAL_DEFAULT
var _demo_done := false




func _ready() -> void:
	call_deferred("_connect_sources")


func _connect_sources() -> void:
	if not Orders.order_finished.is_connected(_on_order_finished):
		Orders.order_finished.connect(_on_order_finished)

	if not HostNet.stage_changed.is_connected(_on_stage_changed):
		HostNet.stage_changed.connect(_on_stage_changed)

	if not Messenger.event_fired.is_connected(_on_event):
		Messenger.event_fired.connect(_on_event)




func enable() -> void:
	if enabled:
		return

	enabled = true
	host_heat.clear()
	recruit_heat.clear()
	_scan_timer = scan_interval


func reset() -> void:
	enabled = false
	_demo_done = false
	focus = {}

	host_heat.clear()
	recruit_heat.clear()
	hidden.clear()
	sealed.clear()

	_scan_timer = scan_interval


func punish_destroy() -> void:
	for r in GameState.team:
		if r != null:
			_add_recruit_heat(r, DESTROY_HEAT_RECRUIT)


func arrest(r: Recruit) -> void:
	_arrest(r)


func heat_up(r: Recruit, amount: float) -> void:
	_add_recruit_heat(r, amount)


func seal(host: String) -> void:
	sealed[host.to_upper()] = SEAL_TIME


func start_demo() -> void:
	if _demo_done or not focus.is_empty():
		return

	var target := _scout()

	if target == null:
		return

	_start_focus("recruit", target.id, 0.0, true, DEMO_TIME)


func lay_low(recruit_id: String) -> String:
	var r := Messenger.get_recruit(recruit_id)

	if r == null:
		return "recruit not found"

	if is_hidden(r):
		return "already hiding"

	if Orders.is_busy(r):
		return "finish or pull back first"

	var hide_time := LAY_LOW_TIME * r.mod_mul("hide")

	hidden[r.id] = hide_time
	recruit_heat[r.id] = float(recruit_heat.get(r.id, 0.0)) * 0.3

	Messenger.send_as(r.id, "Going dark for %d seconds." % int(hide_time))
	Messenger.event("ai_laylow")

	return ""


func pull_back(recruit_id: String) -> String:
	var r := Messenger.get_recruit(recruit_id)

	if r == null:
		return "recruit not found"

	if not Orders.is_busy(r):
		return "no active order"

	Orders.cancel_for(r)
	Messenger.send_as(r.id, "Pulling out. Order dropped.")

	return ""


func is_hidden(r: Recruit) -> bool:
	return r != null and hidden.has(r.id)


func hide_time_left(r: Recruit) -> float:
	return float(hidden.get(r.id, 0.0)) if r != null else 0.0


func is_sealed(host: String) -> bool:
	return sealed.has(host.to_upper())


func seal_time_left(host: String) -> float:
	return float(sealed.get(host.to_upper(), 0.0))


func exposure_label(r: Recruit) -> String:
	if is_hidden(r):
		return "HIDDEN"

	var h := float(recruit_heat.get(r.id, 0.0))

	if h < THRESHOLD * 0.5:
		return "LOW"

	if h < THRESHOLD:
		return "MEDIUM"

	return "HIGH"


func best_recon() -> int:
	var scout := _scout()
	return scout.get_stat("recon") if scout != null else 0


func warning_text() -> String:
	if focus.is_empty():
		return ""

	var level := best_recon()

	if level <= 1:
		return ""

	if level == 2:
		return "AI attention shifting. Target unknown."

	var left := float(focus["left"])
	var target_name := _target_label()

	if level >= 5:
		return "AI FOCUS: %s in %ds" % [target_name, ceili(left)]

	return "AI FOCUS: %s in ~%ds" % [
		target_name,
		int(ceil(left / 10.0)) * 10
	]


func _process(delta: float) -> void:
	_tick_timers(hidden, delta)
	_tick_timers(sealed, delta)

	_decay(host_heat, delta)
	_decay(recruit_heat, delta, true)

	if not focus.is_empty():
		focus["left"] = float(focus["left"]) - delta

		if float(focus["left"]) <= 0.0:
			_resolve()

		return

	if not enabled:
		return

	_scan_timer -= delta

	if _scan_timer <= 0.0:
		_scan_timer = scan_interval

		var pick := _pick_target()

		if not pick.is_empty():
			_start_focus(
				pick["kind"],
				pick["target"],
				pick["heat"],
				false
			)


func _tick_timers(timers: Dictionary, delta: float) -> void:
	for key in timers.keys():
		timers[key] = float(timers[key]) - delta

		if float(timers[key]) <= 0.0:
			timers.erase(key)


func _decay(heat: Dictionary, delta: float, per_recruit := false) -> void:
	for key in heat.keys():
		var rate := HEAT_DECAY

		if per_recruit:
			var r := Messenger.get_recruit(str(key))

			if r != null:
				rate *= 1.0 + r.mod_add("cool")

		heat[key] = float(heat[key]) - rate * delta

		if float(heat[key]) <= 0.0:
			heat.erase(key)


func _on_order_finished(order, success: bool) -> void:
	if order == null or order.recruit == null:
		return

	var r: Recruit = order.recruit

	_add_recruit_heat(
		r,
		RECRUIT_HEAT_FAIL if not success else RECRUIT_HEAT_ORDER
	)

	if not success:
		_add_host_heat(order.host, HOST_HEAT_FAIL)
	elif order.action == HostData.Action.FILES:
		_add_host_heat(order.host, HOST_HEAT_FILES)


func _on_stage_changed(host: String, stage: int) -> void:
	if host == HostNet.start_host:
		return

	if stage == HostData.Stage.DESTROYED:
		host_heat.erase(host)
		return

	_add_host_heat(host, HOST_HEAT_STAGE)


func _add_host_heat(host: String, amount: float) -> void:
	host_heat[host] = float(host_heat.get(host, 0.0)) + amount


func _add_recruit_heat(r: Recruit, base: float) -> void:
	var relief := 1.0 - r.get_stat("hygiene") * HYGIENE_RELIEF

	relief += r.mod_add("heat")

	relief = maxf(relief, 0.25)

	recruit_heat[r.id] = (
		float(recruit_heat.get(r.id, 0.0))
		+ base * relief
	)


func _pick_target() -> Dictionary:
	var best: Dictionary = {}
	var best_score := 0.0

	for host in host_heat:
		var h := float(host_heat[host])

		if h < THRESHOLD or sealed.has(host):
			continue

		if HostNet.get_stage(host) == HostData.Stage.DESTROYED:
			continue

		var score := h * randf_range(0.8, 1.2)

		if score > best_score:
			best_score = score
			best = {
				"kind": "host",
				"target": host,
				"heat": h
			}

	for rid in recruit_heat:
		var h := float(recruit_heat[rid])
		var r := Messenger.get_recruit(rid)

		if h < THRESHOLD or r == null or is_hidden(r):
			continue

		var score := h * randf_range(0.8, 1.2)

		if score > best_score:
			best_score = score
			best = {
				"kind": "recruit",
				"target": rid,
				"heat": h
			}

	return best


func _start_focus(
	kind: String,
	target: String,
	heat: float,
	demo: bool,
	seconds: float = -1.0
) -> void:
	var total := seconds

	if total <= 0.0:
		total = clampf(
			FOCUS_TIME_MAX - heat * 0.4,
			FOCUS_TIME_MIN,
			FOCUS_TIME_MAX
		)

	focus = {
		"kind": kind,
		"target": target,
		"left": total,
		"total": total,
		"demo": demo
	}

	focus_started.emit(kind, target, total)

	_announce()
	Messenger.event("ai_focus_started")


func _announce() -> void:
	var scout := _scout()

	if scout == null:
		return

	var level: int = scout.get_stat("recon")

	if level <= 1:
		return

	if level == 2:
		Messenger.send_as(
			scout.id,
			"Something's stirring in the network. Can't tell what."
		)
		return

	var secs := int(ceil(float(focus["left"]) / 10.0)) * 10

	Messenger.send_as(
		scout.id,
		"Heads up. The AI is turning toward %s. About %d seconds." % [
			_target_label(),
			secs
		]
	)


func _resolve() -> void:
	var kind: String = focus["kind"]
	var target: String = focus["target"]
	var demo: bool = focus.get("demo", false)

	focus = {}
	_scan_timer = scan_interval

	var outcome := ""

	if kind == "host":
		outcome = _resolve_host(target, demo)
	else:
		outcome = _resolve_recruit(target, demo)

	focus_resolved.emit(kind, target, outcome)

	if demo:
		_demo_done = true
		enable()

	Messenger.event("ai_focus_resolved")


func _resolve_host(host: String, demo: bool) -> String:
	if HostNet.get_stage(host) == HostData.Stage.DESTROYED:
		host_heat.erase(host)
		return "gone"

	if demo:
		_notify_scout(
			"AI inspected %s. Nothing this time. Next time it locks the host down."
			% host
		)
		return "demo"

	for r in GameState.team.duplicate():
		if r == null:
			continue

		var order = Orders.get_order_for(r)

		if order == null or order.host != host:
			continue

		if randf() < _arrest_chance(r):
			_arrest(r)
		else:
			Orders.cancel_for(r)
			Messenger.send_as(
				r.id,
				"AI hit %s while I was inside. I got out, order dropped."
				% host
			)

	host_heat.erase(host)
	sealed[host] = SEAL_TIME

	_notify_scout(
		"AI sealed %s for %d seconds."
		% [host, int(SEAL_TIME)]
	)

	Messenger.event("ai_sealed:" + host)

	return "sealed"


func _resolve_recruit(recruit_id: String, demo: bool) -> String:
	var r := Messenger.get_recruit(recruit_id)

	if r == null:
		return "gone"

	var heat := float(recruit_heat.get(r.id, 0.0))

	if is_hidden(r):
		recruit_heat[r.id] = heat * 0.3
		Messenger.send_as(r.id, "AI came looking. I wasn't there.")
		return "safe"

	if demo:
		recruit_heat[r.id] = heat * 0.5
		Messenger.send_as(
			r.id,
			"They questioned me. I talked my way out. Next time I might not."
		)
		return "demo"

	var chance := _arrest_chance(r)
	var roll := randf()

	print(
		"[AI DEBUG] %s | Heat: %.1f | Hygiene: %d | Chance: %.1f%% | Roll: %.3f"
		% [
			r.id,
			heat,
			r.get_stat("hygiene"),
			chance * 100.0,
			roll
		]
	)

	if roll < chance:
		_arrest(r)
		return "arrested"

	recruit_heat[r.id] = heat * 0.5

	Messenger.send_as(
		r.id,
		"They questioned me and let me go. I'm burning hot. Keep me quiet for a while."
	)

	return "released"


func _arrest_chance(r: Recruit) -> float:
	var heat := float(recruit_heat.get(r.id, 0.0))

	var chance := (
		ARREST_BASE
		+ heat * ARREST_PER_HEAT
		- r.get_stat("hygiene") * ARREST_HYGIENE_RELIEF
		+ r.mod_add("arrest")
	)

	return clampf(chance, 0.15, 0.85)


func _arrest(r: Recruit) -> void:
	Messenger.send_as(r.id, "They found me. Don't reply.")

	Orders.cancel_for(r)

	recruit_heat.erase(r.id)
	hidden.erase(r.id)

	GameState.remove_recruit(r.id)

	recruit_arrested.emit(r)
	Messenger.event("arrested:" + r.id)


func _scout() -> Recruit:
	var best: Recruit = null
	var best_recon := -1

	for r in GameState.team:
		if r == null:
			continue

		var value: int = r.get_stat("recon")

		if value > best_recon:
			best_recon = value
			best = r

	return best


func _notify_scout(message: String) -> void:
	var scout := _scout()

	if scout != null:
		Messenger.send_as(scout.id, message)


func _target_label() -> String:
	if focus.is_empty():
		return ""

	if focus["kind"] == "host":
		return str(focus["target"])

	var r := Messenger.get_recruit(str(focus["target"]))

	return r.display_name.to_upper() if r != null else "UNKNOWN"


func _on_event(event_name: String) -> void:
	match event_name:
		"tutorial_complete":
			enable()

		"ai_demo":
			start_demo()


func debug_command(args: PackedStringArray) -> String:
	if args.size() < 2:
		return "Usage: debug ai host HOST | recruit ID | demo"

	enabled = true

	match args[1].to_lower():
		"host":
			if args.size() < 3:
				return "Usage: debug ai host HOST"

			_start_focus(
				"host",
				args[2].to_upper(),
				0.0,
				false,
				40.0
			)

			return "AI focus on host %s (40s)." % args[2].to_upper()

		"recruit":
			if args.size() < 3:
				return "Usage: debug ai recruit ID"

			if not focus.is_empty():
				return "AI focus is already active. Wait for resolution."

			var recruit_id := args[2].to_lower()

			if Messenger.get_recruit(recruit_id) == null:
				return "Recruit not found: " + recruit_id

			_start_focus(
				"recruit",
				recruit_id,
				0.0,
				false,
				40.0
			)

			return "AI focus on %s (40s)." % recruit_id

		"demo":
			_demo_done = false
			start_demo()
			return "Demo focus started."

	return "Usage: debug ai host HOST | recruit ID | demo"
