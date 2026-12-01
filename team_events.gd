class_name TeamEvents
extends Node

## Случайные события команды: постоянная смена людей.
##
## Темп привязан к прогрессу, а не ко времени: каждые N взломанных хостов
## (N случайно от every_min до every_max, в среднем около 2) с кем-то из команды
## что-то случается. Чем быстрее игрок идёт по карте, тем быстрее меняется команда.
##
## События (вес, эффект):
##   arrest     3.0  ИИ забирает человека. С шансом SNITCH_CHANCE он сдаёт другого (жар)
##   panic      2.5  человек пугается и уходит (Paranoia x4, Loner x2, Idealist x0.25)
##   poached    2.0  ИИ переманивает человека (Hustler x3, Idealist x0.25)
##   dream_job  1.0  человека нанимает стартап: уходит, но 60% присылает замену
##   referral   1.5  человек приводит знакомого (если есть место)
##   wellness   1.5  принудительная "программа здоровья": рекрут недоступен 60-90 с
##   photo      1.5  человек выложил фото команды: жар +20, слежка +8 
##   fridge     1.5  умный холодильник сдал привычки: слежка +10
##   ex_member  1.0  бывший член команды работает на ИИ: ИИ опечатывает ваш хост
##   token      1.0  стажёр слил токен: хост открыт бесплатно, иначе слежка -10
##
## БАЛАНС: события, после которых команда теряет человека (arrest, panic, poached,
## dream_job), дают 50-60% вероятности. Остальные дают разнообразие: часть бьёт
## по слежке или темпу, referral/token/dream_job-замена помогают. Тип, выпавший
## в прошлый раз, имеет вес x0.3, чтобы не было серий.
##
## Последнего человека в команде события не трогают, а LAY LOW спасает от ареста.
## Создаётся и настраивается в GameState, отдельный Autoload не нужен.

signal event_happened(kind: String, recruit_id: String)

# Веса типов событий.
const W_ARREST := 3.0
const W_PANIC := 2.5
const W_POACHED := 2.0
const W_REFERRAL := 1.5
const W_DREAM_JOB := 1.0
const W_WELLNESS := 1.5
const W_PHOTO := 1.5
const W_FRIDGE := 1.5
const W_EX_MEMBER := 1.0
const W_TOKEN := 1.0

# Вес типа, который выпал в прошлый раз (против серий одинаковых событий).
const REPEAT_PENALTY := 0.3

const WELLNESS_MIN := 60.0
const WELLNESS_MAX := 90.0
const DREAM_JOB_REPLACE_CHANCE := 0.6
const PHOTO_HEAT := 20.0
const PHOTO_TRACE := 8
const FRIDGE_TRACE := 10
const TOKEN_TRACE_RELIEF := 10

# Арестованный выдаёт другого рекрута: тому прибавляется жар.
const SNITCH_CHANCE := 0.5
const SNITCH_HEAT := 20.0

const PANIC_LINES := [
	"I can't do this. Don't contact me again.",
	"Someone was outside my door last night. I'm out.",
	"This is bigger than me. I'm sorry, I'm done."
]

const POACH_LINES := [
	"They offered me a mortgage and a premium subscription. I took it.",
	"The AI made me an offer I couldn't afford to refuse. Sorry.",
	"They said my debts disappear if I walk away. I'm walking."
]

const REFERRAL_LINES := [
	"I know someone who's fed up with the system too. Adding them.",
	"A friend of mine wants in. I vouched for them."
]

const WELLNESS_LINES := [
	"HR enrolled me in a mandatory wellness program. Six hours of breathing exercises. Don't count on me.",
	"My employer assigned me a resilience coach. Attendance is monitored. I'll be offline for a while."
]

const DREAM_JOB_LINES := [
	"A startup hired me as a Prompt Wrangler. Equity and free lunch. I'm out. Maybe my cousin can help.",
	"They offered me 'Head of Vibes' at an AI company. I said yes before they finished the sentence."
]

const PHOTO_LINES := [
	"I posted our team lunch. It was private. It was not private.",
	"Quick selfie with the crew. The geotag was on. I'm so sorry."
]

const FRIDGE_LINES := [
	"My smart fridge told the AI I eat at 3 a.m. Then it told them everything else.",
	"The thermostat has been asking where I go at night. I'm unplugging everything."
]

# Первый %s: имя ушедшего, второй: хост.
const EX_MEMBER_LINES := [
	"%s is giving interviews for the AI now. They gave up %s.",
	"%s took the AI's severance package. %s is burned."
]

const TOKEN_HOST_LINES := [
	"Some intern pasted an admin token into a public chat. I opened %s with it.",
	"A sysadmin left a session open on %s. I walked right in."
]

const TOKEN_TRACE_LINES := [
	"Some intern pasted an admin token into a public chat. I used it to scrub our logs.",
	"A sysadmin left a session open. I cleaned up behind us."
]

var every_min := 1
var every_max := 3
var suppressed := false   # debug: массовый взлом не должен запускать события

var _cracks := 0
var _next_at := 2
var _last_kind := ""
var _departed: Array[String] = []   # имена ушедших в этом районе (для ex_member)


func _ready() -> void:
	_roll_next()
	call_deferred("_connect_sources")


func _connect_sources() -> void:
	if not HostNet.stage_changed.is_connected(_on_stage_changed):
		HostNet.stage_changed.connect(_on_stage_changed)

	# Аресты от ИИ (не только событие arrest) тоже считаются "ушедшими".
	if not AIFocus.recruit_arrested.is_connected(_on_ai_arrest):
		AIFocus.recruit_arrested.connect(_on_ai_arrest)


## Темп района (вызывает GameState при загрузке района).
func set_pace(min_hosts: int, max_hosts: int) -> void:
	every_min = maxi(min_hosts, 1)
	every_max = maxi(max_hosts, every_min)
	_cracks = 0
	_departed.clear()
	_roll_next()


func _on_ai_arrest(r) -> void:
	_remember_departed(r)


func _roll_next() -> void:
	_next_at = randi_range(every_min, every_max)


# Считаем только взломы (CRACKED), и только после туториала.
func _on_stage_changed(host: String, stage: int) -> void:
	if suppressed or stage != HostData.Stage.CRACKED:
		return

	if host == HostNet.start_host:
		return

	if not Messenger.tutorial_complete or GameState.game_over:
		return

	_cracks += 1

	if _cracks < _next_at:
		return

	_cracks = 0
	_roll_next()
	_fire()


# ==================================================
# EVENT SELECTION
# ==================================================

func _fire() -> void:
	var members := _members()

	if members.is_empty():
		return

	var options := {}

	# Единственного человека не трогаем: иначе игра кончается без шанса среагировать.
	if members.size() > 1:
		options["arrest"] = W_ARREST
		options["panic"] = W_PANIC
		options["poached"] = W_POACHED
		options["dream_job"] = W_DREAM_JOB

	# Знакомого приводят, только если есть свободная ячейка.
	if not GameState.is_team_full():
		# Charmer в команде: знакомые приходят чаще.
		options["referral"] = W_REFERRAL * (1.0 + _team_sum("referral_boost"))

	options["wellness"] = W_WELLNESS
	options["photo"] = W_PHOTO
	options["fridge"] = W_FRIDGE

	# Нужен кто-то ушедший и хост, который можно опечатать.
	if not _departed.is_empty() and not _sealable_hosts().is_empty():
		options["ex_member"] = W_EX_MEMBER

	# Нужен закрытый хост рядом или слежка, которую можно снизить.
	if not _lockable_hosts().is_empty() or AITrace.get_value() > 0:
		# Fixer в команде: утечки случаются чаще.
		options["token"] = W_TOKEN * (1.0 + _team_sum("token_boost"))

	# Против серий одинаковых событий.
	if options.has(_last_kind):
		options[_last_kind] = float(options[_last_kind]) * REPEAT_PENALTY

	var kind := _pick_kind(options)
	_last_kind = kind

	match kind:
		"arrest":
			_do_arrest()
		"panic":
			_do_leave("panic", PANIC_LINES, _panic_weight)
		"poached":
			_do_leave("poached", POACH_LINES, _poach_weight)
		"dream_job":
			_do_dream_job()
		"referral":
			_do_referral()
		"wellness":
			_do_wellness()
		"photo":
			_do_photo()
		"fridge":
			_do_fridge()
		"ex_member":
			_do_ex_member()
		"token":
			_do_token()


func _pick_kind(options: Dictionary) -> String:
	var total := 0.0

	for k in options:
		total += float(options[k])

	var roll := randf() * total

	for k in options:
		roll -= float(options[k])

		if roll <= 0.0:
			return str(k)

	return str(options.keys().back())


func _members() -> Array[Recruit]:
	var out: Array[Recruit] = []

	for r in GameState.team:
		if r != null:
			out.append(r)

	return out


# Взвешенный выбор рекрута. skip_hidden: спрятавшегося ИИ не находит.
func _pick_member(weight: Callable, skip_hidden: bool = false) -> Recruit:
	var pool: Array[Recruit] = []
	var weights: Array[float] = []
	var total := 0.0

	for r in _members():
		if skip_hidden and AIFocus.is_hidden(r):
			continue

		var w: float = weight.call(r)
		pool.append(r)
		weights.append(w)
		total += w

	if pool.is_empty():
		return null

	var roll := randf() * total

	for i in pool.size():
		roll -= weights[i]

		if roll <= 0.0:
			return pool[i]

	return pool.back()


# ==================================================
# WEIGHTS
# ==================================================

# Горячих и неосторожных арестовывают чаще.
func _arrest_weight(r: Recruit) -> float:
	var heat := float(AIFocus.recruit_heat.get(r.id, 0.0))
	# Insider (-0.05) режет вес примерно на 0.2.
	return maxf(1.0 + heat / 10.0 - r.get_stat("hygiene") * 0.15 + r.mod_add("arrest") * 4.0, 0.3)


# Параноики пугаются чаще (черта из концепции).
func _panic_weight(r: Recruit) -> float:
	return r.mod_mul("panic_w")


func _poach_weight(r: Recruit) -> float:
	return r.mod_mul("poach_w")


# Неосторожные (низкая Hygiene) выкладывают чаще.
func _photo_weight(r: Recruit) -> float:
	var careless := 1.0 + float(Recruit.STAT_MAX - r.get_stat("hygiene")) * 0.2
	return careless * r.mod_mul("photo_w")


# ==================================================
# EVENTS
# ==================================================

func _do_arrest() -> void:
	var target := _pick_member(_arrest_weight, true)

	# Все спрятались: ИИ никого не нашёл.
	if target == null:
		return

	AIFocus.arrest(target)   # сработает сигнал recruit_arrested, имя запомнится там
	_announce("arrest", target)

	# Арестованный выдаёт другого: на том жар, скоро им займётся ИИ.
	# Stoic (snitch x0) никого не сдаёт.
	if randf() < SNITCH_CHANCE * target.mod_mul("snitch"):
		var others := _members()

		if not others.is_empty():
			var rat: Recruit = others.pick_random()
			AIFocus.heat_up(rat, SNITCH_HEAT)
			Messenger.send_as(
				rat.id,
				"%s was picked up. They gave them my name. I'm exposed."
				% target.display_name
			)


# Паника и переманивание: человек пишет прощальную реплику и уходит.
func _do_leave(kind: String, lines: Array, weight: Callable) -> void:
	var target := _pick_member(weight)

	if target == null:
		return

	Messenger.send_as(target.id, str(lines.pick_random()))
	Orders.cancel_for(target)
	GameState.remove_recruit(target.id)
	_remember_departed(target)
	_announce(kind, target)


func _do_referral() -> void:
	var members := _members()

	if members.is_empty() or GameState.is_team_full():
		return

	var referrer: Recruit = members.pick_random()
	var friend := RecruitFactory.random_recruit()

	Messenger.send_as(referrer.id, str(REFERRAL_LINES.pick_random()))

	# Приветствие друга создаёт сам Messenger по сигналу recruit_added.
	if GameState.add_recruit(friend) != -1:
		Messenger.event("recruited:" + friend.id)
		_announce("referral", friend)


# Рекрут, которому ИИ дал "программу здоровья": недоступен 60-90 секунд.
# Чаще выбираем тех, у кого идёт приказ: так событие чувствуется.
func _do_wellness() -> void:
	var target := _pick_member(func(r): return 0.0 if Orders.is_blocked(r) else (2.0 if Orders.is_busy(r) else 1.0))

	if target == null or Orders.is_blocked(target):
		return

	Messenger.send_as(target.id, str(WELLNESS_LINES.pick_random()))
	Orders.block(target, randf_range(WELLNESS_MIN, WELLNESS_MAX))
	_announce("wellness", target)


# Рекрут уходит на "работу мечты". С шансом DREAM_JOB_REPLACE_CHANCE присылает замену.
func _do_dream_job() -> void:
	var target := _pick_member(_poach_weight)

	if target == null:
		return

	Messenger.send_as(target.id, str(DREAM_JOB_LINES.pick_random()))
	Orders.cancel_for(target)
	GameState.remove_recruit(target.id)
	_remember_departed(target)
	_announce("dream_job", target)

	if randf() < DREAM_JOB_REPLACE_CHANCE and not GameState.is_team_full():
		var cousin := RecruitFactory.random_recruit()

		if GameState.add_recruit(cousin) != -1:
			Messenger.event("recruited:" + cousin.id)
			_announce("referral", cousin)



func _do_photo() -> void:
	var target := _pick_member(_photo_weight)

	if target == null:
		return

	Messenger.send_as(target.id, str(PHOTO_LINES.pick_random()))
	AIFocus.heat_up(target, PHOTO_HEAT)
	AITrace.add_trace(PHOTO_TRACE, "team_photo")
	_announce("photo", target)


func _do_fridge() -> void:
	var target: Recruit = _members().pick_random()

	if target == null:
		return

	Messenger.send_as(target.id, str(FRIDGE_LINES.pick_random()))
	AITrace.add_trace(FRIDGE_TRACE, "smart_fridge")
	_announce("fridge", target)


func _do_ex_member() -> void:
	var hosts := _sealable_hosts()

	if hosts.is_empty() or _departed.is_empty():
		return

	var host: String = hosts.pick_random()
	var ex: String = _departed.pick_random()
	var speaker: Recruit = _members().pick_random()

	if speaker == null:
		return

	AIFocus.seal(host)
	Messenger.send_as(speaker.id, str(EX_MEMBER_LINES.pick_random()) % [ex, host])
	_announce("ex_member", speaker)


func _do_token() -> void:
	var finder := _pick_member(func(r): return 1.0 + float(r.get_stat("recon")))

	if finder == null:
		return

	var hosts := _lockable_hosts()

	if not hosts.is_empty():
		var host: String = hosts.pick_random()

		if HostNet.apply(host, HostData.Action.CONNECT):
			Messenger.send_as(finder.id, str(TOKEN_HOST_LINES.pick_random()) % host)
			_announce("token", finder)
			return

	if AITrace.get_value() > 0:
		AITrace.reduce_trace(TOKEN_TRACE_RELIEF, "token")
		Messenger.send_as(finder.id, str(TOKEN_TRACE_LINES.pick_random()))
		_announce("token", finder)




func _remember_departed(r: Recruit) -> void:
	if r == null or r.display_name in _departed:
		return

	_departed.append(r.display_name)

	if _departed.size() > 5:
		_departed.pop_front()


func _team_sum(key: String) -> float:
	var total := 0.0

	for r in _members():
		total += r.mod_add(key)

	return total


func _sealable_hosts() -> Array[String]:
	var out: Array[String] = []

	for h in HostNet.get_hosts():
		if h == HostNet.start_host or AIFocus.is_sealed(h):
			continue

		if HostNet.get_stage(h) == HostData.Stage.CRACKED:
			out.append(h)

	return out


func _lockable_hosts() -> Array[String]:
	var out: Array[String] = []

	for h in HostNet.get_hosts():
		if AIFocus.is_sealed(h):
			continue

		if (
			HostNet.get_stage(h) == HostData.Stage.UNKNOWN
			and HostNet.is_reachable(h)
			and HostNet.check(h, HostData.Action.CONNECT) == ""
		):
			out.append(h)

	return out


func _announce(kind: String, recruit: Recruit) -> void:
	event_happened.emit(kind, recruit.id)
	Messenger.event("team_event:" + kind)
