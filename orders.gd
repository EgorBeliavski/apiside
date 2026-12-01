extends Node

signal order_started(order)
signal order_finished(order, success: bool)
signal order_cancelled(order)

const BASE_FAIL := 0.05
const FAIL_PER_PROTECTION := 0.08
const FAIL_PER_HYGIENE := 0.04

const MIN_FAIL := 0.02
const MAX_FAIL := 0.60
const STAT_SPEED := 0.4
const HYGIENE_KEY := "hygiene"

var time_scale := 1.0
var risk_modifier := 0.0


class Order:
	var id: int
	var recruit: Recruit
	var host: String
	var action: int
	var duration: float
	var elapsed := 0.0
	var fail_chance: float

	func progress() -> float:
		if duration <= 0.0:
			return 1.0
		return clampf(elapsed / duration, 0.0, 1.0)

	func time_left() -> float:
		return maxf(duration - elapsed, 0.0)


var _orders: Array[Order] = []
var _blocked: Dictionary = {}  
var _next_id := 1


func _ready() -> void:
	if not GameState.recruit_removed.is_connected(_on_recruit_removed):
		GameState.recruit_removed.connect(_on_recruit_removed)


func _exit_tree() -> void:
	if GameState.recruit_removed.is_connected(_on_recruit_removed):
		GameState.recruit_removed.disconnect(_on_recruit_removed)


func _process(delta: float) -> void:
	for id in _blocked.keys():
		_blocked[id] = float(_blocked[id]) - delta * time_scale

		if float(_blocked[id]) <= 0.0:
			_blocked.erase(id)

	for i in range(_orders.size() - 1, -1, -1):
		var order := _orders[i]

		order.elapsed += delta * time_scale

		if order.elapsed >= order.duration:
			_orders.remove_at(i)
			_finish(order)




func issue(recruit: Recruit, host: String, action: int) -> String:
	if recruit == null:
		return "invalid recruit"

	if not GameState.has_recruit(recruit.id):
		return "recruit is not in team"

	if is_busy(recruit):
		return "busy"

	if is_blocked(recruit):
		return "unavailable (%ds)" % ceili(block_time_left(recruit))

	var error := HostNet.check(host, action)
	if error != "":
		return error

	for order in _orders:
		if order.host == host and order.action == action:
			return "already in progress"

	var order := Order.new()
	order.id = _next_id
	_next_id += 1

	order.recruit = recruit
	order.host = host
	order.action = action
	order.duration = _calc_duration(recruit, host, action) * _gamble_factor(recruit)
	order.fail_chance = _calc_fail_chance(recruit, host)

	_orders.append(order)
	order_started.emit(order)

	return ""


func block(recruit: Recruit, seconds: float) -> void:
	if recruit == null:
		return

	cancel_for(recruit)
	_blocked[recruit.id] = seconds


func is_blocked(recruit: Recruit) -> bool:
	return recruit != null and _blocked.has(recruit.id)


func block_time_left(recruit: Recruit) -> float:
	return float(_blocked.get(recruit.id, 0.0)) if recruit != null else 0.0


func is_busy(recruit: Recruit) -> bool:
	return get_order_for(recruit) != null


func get_order_for(recruit: Recruit) -> Order:
	if recruit == null:
		return null

	for order in _orders:
		if order.recruit.id == recruit.id:
			return order

	return null


func get_all_orders() -> Array[Order]:
	return _orders.duplicate()


func cancel_for(recruit: Recruit) -> void:
	var order := get_order_for(recruit)

	if order == null:
		return

	_orders.erase(order)
	order_cancelled.emit(order)


func cancel_all() -> void:
	_blocked.clear()

	for i in range(_orders.size() - 1, -1, -1):
		var order := _orders[i]
		_orders.remove_at(i)
		order_cancelled.emit(order)




func preview_duration(recruit: Recruit, host: String, action: int) -> float:
	if recruit == null or not HostNet.exists(host):
		return 0.0

	return _calc_duration(recruit, host, action)


func preview_fail_chance(recruit: Recruit, host: String) -> float:
	if recruit == null or not HostNet.exists(host):
		return 0.0

	return _calc_fail_chance(recruit, host)





func _finish(order: Order) -> void:
	var success := randf() >= order.fail_chance

	if success and HostNet.check(order.host, order.action) != "":
		success = false

	if success:
		HostNet.apply(
			order.host,
			order.action,
			order.recruit.get_stat("recon") + int(order.recruit.mod_add("files"))
		)

	AITrace.register_operation(
		order.host,
		order.action,
		not success
	)

	order_finished.emit(order, success)


func _on_recruit_removed(recruit: Recruit, _slot: int) -> void:
	cancel_for(recruit)
	_blocked.erase(recruit.id)




func _calc_duration(recruit: Recruit, host: String, action: int) -> float:
	var base_time: float = HostData.ACTION_BASE_TIME[action]
	var protection: int = HostNet.get_protection(host)
	var stat_key: String = HostData.ACTION_STAT[action]
	var stat: int = recruit.get_stat(stat_key)

	var time := base_time * (1.0 + protection * 0.5) / (1.0 + stat * STAT_SPEED)

	return time * maxf(1.0 + recruit.mod_add("time"), 0.5)


func _gamble_factor(recruit: Recruit) -> float:
	var spread := recruit.mod_add("gamble")

	if spread <= 0.0:
		return 1.0

	return 1.0 + randf_range(-spread, spread)


func _calc_fail_chance(recruit: Recruit, host: String) -> float:
	var protection: int = HostNet.get_protection(host)
	var hygiene: int = recruit.get_stat(HYGIENE_KEY)

	var chance := (
		BASE_FAIL
		+ protection * FAIL_PER_PROTECTION
		- hygiene * FAIL_PER_HYGIENE
		+ risk_modifier
	)

	chance += recruit.mod_add("fail")

	return clampf(chance, MIN_FAIL, MAX_FAIL)
