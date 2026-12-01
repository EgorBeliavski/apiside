class_name RecruitFactory
extends RefCounted

const NAMES := ["Emma", "Liam", "Noah", "Ethan", "Mia", "Lucas", "Chloe", "Jack",
	"Grace", "Henry", "Ruby", "Oscar", "Alice", "Felix", "Nora", "Owen",
	"Clara", "Hugo", "Ivy", "Leo", "Sofia", "Adam", "Tessa", "Marco",
	"Elena", "Jonas", "Lena", "Piper", "Rhys", "Walt", "Greta", "Mason"]
const COLORS := ["#4aa3ff", "#ff7a59", "#b07cff", "#ffd24a", "#4ad6a7", "#ff5c8a"]

const TRAITS := ["paranoia", "reckless", "perfectionist", "loner", "idealist", "hustler", "insider",
	"stoic", "gambler", "archivist", "cool_head", "charmer", "shadow", "fixer"]
const SECOND_TRAIT_CHANCE := 0.3
const TRAIT_CONFLICTS := [["reckless", "perfectionist"], ["loner", "charmer"]]   # противоположности вместе не выпадают

const HAIR_TINTS := ["#ffffff", "#d9b382", "#8a5a3b", "#3b2b24", "#d6523a", "#7fb2e5", "#b07cff"]

const SKIN_TINTS := ["#f6d9c2", "#efc4a0", "#dca679", "#c68642", "#9a6638", "#6b4429"]

const STORY := {
	"orlov": {"name": "Orlov", "color": "#4aa3ff", "stats": [2, 2, 2, 2], "hair": 0, "hair_tint": "#8a5a3b", "body": 0, "face": 0, "skin_tint": "#efc4a0"},
	"brandt": {"name": "Brandt", "color": "#ffd24a", "stats": [2, 2, 2, 2], "hair": 4, "hair_tint": "#3b2b24", "body": 2, "face": 2, "skin_tint": "#9a6638"},
}

static var _used_names: Array[String] = []    


static func story(key: String) -> Recruit:
	var d: Dictionary = STORY[key]
	var r := Recruit.new()
	r.id = key
	r.display_name = d["name"]
	r.color = Color(d["color"])
	r.stats = _stats_from_array(d["stats"])
	r.hair = int(d.get("hair", 0))
	r.hair_tint = Color(str(d.get("hair_tint", "#ffffff")))
	r.body = int(d.get("body", 0))
	r.face = int(d.get("face", 0))
	r.skin_tint = Color(str(d.get("skin_tint", "#efc4a0")))
	return r


static func random_recruit(rng: RandomNumberGenerator = null) -> Recruit:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var r := Recruit.new()
	r.display_name = _pick_name(rng)
	r.id = "r_%s_%d" % [r.display_name.to_lower(), rng.randi() % 100000]
	r.color = Color(COLORS[rng.randi() % COLORS.size()])
	r.stats = _stats_from_array(_roll_stats(rng))
	r.traits = _roll_traits(rng)
	r.hair = rng.randi() % LookAtlas.HAIR_COUNT
	r.hair_tint = Color(HAIR_TINTS[rng.randi() % HAIR_TINTS.size()])
	r.body = rng.randi() % LookAtlas.BODY_COUNT
	r.face = rng.randi() % LookAtlas.FACE_COUNT
	r.skin_tint = Color(SKIN_TINTS[rng.randi() % SKIN_TINTS.size()])
	return r




static func _roll_stats(rng: RandomNumberGenerator) -> Array:
	var values := [
		rng.randi_range(4, 5),  
		3,                       
		rng.randi_range(1, 2),   
		rng.randi_range(1, 2)    
	]

	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = values[i]
		values[i] = values[j]
		values[j] = tmp

	return values


static func _roll_traits(rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	var first: String = TRAITS[rng.randi() % TRAITS.size()]
	out.append(first)

	if rng.randf() < SECOND_TRAIT_CHANCE:
		var rest: Array[String] = []

		for t in TRAITS:
			if t != first and not _conflicts(first, t):
				rest.append(t)

		if not rest.is_empty():
			out.append(rest[rng.randi() % rest.size()])

	return out


static func _conflicts(a: String, b: String) -> bool:
	for pair in TRAIT_CONFLICTS:
		if a in pair and b in pair:
			return true

	return false


static func _pick_name(rng: RandomNumberGenerator) -> String:
	var free := NAMES.filter(func(n): return n not in _used_names)
	var n: String
	if free.is_empty():
		n = "%s%d" % [NAMES[rng.randi() % NAMES.size()], rng.randi_range(2, 99)]
	else:
		n = free[rng.randi() % free.size()]
	_used_names.append(n)
	return n


static func _stats_from_array(a: Array) -> Dictionary:
	var d := {}
	for i in Recruit.STAT_KEYS.size():
		d[Recruit.STAT_KEYS[i]] = a[i]
	return d
