extends Node

signal trace_changed(value: int, previous: int)
signal alert_level_changed(level: int)
signal lockdown_started

const MAX_TRACE := 100

const ALERT_THRESHOLDS := [25, 50, 75, 100]

const ACTION_TRACE := {
	HostData.Action.CONNECT: 2,
	HostData.Action.CRACK: 4,
	HostData.Action.FILES: 3,
}

const PASSIVE_DECAY_RATE := 1.5 / 10.0
const LAY_LOW_DECAY_RATE := 1.5 / 3.0
const HYGIENE_DECAY_BONUS := 0.15

var value := 0
var enabled := false
var lockdown := false

var alert_level := 0

var _decay_fraction := 0.0


func _ready() -> void:
	enabled = true


func _process(delta: float) -> void:
	if not enabled or lockdown or value <= 0:
		_decay_fraction = 0.0
		return

	var decay_rate := _get_decay_rate()

	if decay_rate <= 0.0:
		return

	_decay_fraction += delta * decay_rate

	var amount := floori(_decay_fraction)

	if amount <= 0:
		return

	_decay_fraction -= amount

	var reason := "passive"

	if _get_hidden_recruit_count() > 0:
		reason = "lay_low"

	reduce_trace(amount, reason)

	if value <= 0:
		_decay_fraction = 0.0


func _get_decay_rate() -> float:
	var focus_node := get_node_or_null("/root/AIFocus")

	if focus_node == null:
		return PASSIVE_DECAY_RATE

	var hidden: Dictionary = focus_node.get("hidden")

	if hidden.is_empty():
		return PASSIVE_DECAY_RATE

	var total_rate := 0.0

	for recruit_id in hidden.keys():
		var recruit := Messenger.get_recruit(str(recruit_id))

		if recruit == null:
			continue

		var hygiene: int = recruit.get_stat("hygiene")

		var multiplier := (
			1.0 + float(hygiene) * HYGIENE_DECAY_BONUS
		)

		total_rate += LAY_LOW_DECAY_RATE * multiplier

	if total_rate <= 0.0:
		return PASSIVE_DECAY_RATE

	return total_rate


func _get_hidden_recruit_count() -> int:
	var focus_node := get_node_or_null("/root/AIFocus")

	if focus_node == null:
		return 0

	var hidden: Dictionary = focus_node.get("hidden")
	var count := 0

	for recruit_id in hidden.keys():
		if Messenger.get_recruit(str(recruit_id)) != null:
			count += 1

	return count


func add_trace(amount: int, reason: String = "") -> void:
	if not enabled or lockdown or amount <= 0:
		return

	var previous := value

	var cap := MAX_TRACE - 1 if _in_tutorial() else MAX_TRACE
	value = clampi(value + amount, 0, cap)

	if value == previous:
		return

	trace_changed.emit(value, previous)
	_update_alert_level()

	if value >= MAX_TRACE:
		_start_lockdown()


func _in_tutorial() -> bool:
	var messenger := get_node_or_null("/root/Messenger")

	return messenger != null and not bool(messenger.get("tutorial_complete"))


func reduce_trace(amount: int, _reason: String = "") -> void:
	if lockdown or amount <= 0:
		return

	var previous := value
	value = clampi(value - amount, 0, MAX_TRACE)

	if value == previous:
		return

	trace_changed.emit(value, previous)
	_update_alert_level()


func register_operation(host: String, action: int, failed: bool) -> void:
	if not HostNet.exists(host):
		return

	var protection := HostNet.get_protection(host)
	var amount := int(ACTION_TRACE.get(action, 2))

	amount += protection

	if failed:
		amount = int(ceil(amount * 1.5))

	add_trace(amount, "operation:" + host)


func _update_alert_level() -> void:
	var new_level := 0

	for threshold in ALERT_THRESHOLDS:
		if value >= threshold:
			new_level += 1

	if new_level != alert_level:
		alert_level = new_level
		alert_level_changed.emit(alert_level)


func _start_lockdown() -> void:
	if lockdown:
		return

	lockdown = true
	_decay_fraction = 0.0
	value = MAX_TRACE

	lockdown_started.emit()
	trace_changed.emit(value, value - 1)


func reset() -> void:
	value = 0
	alert_level = 0
	lockdown = false
	_decay_fraction = 0.0

	trace_changed.emit(0, MAX_TRACE)
	alert_level_changed.emit(0)


func get_value() -> int:
	return value


func get_alert_level() -> int:
	return alert_level


func is_locked_down() -> bool:
	return lockdown
