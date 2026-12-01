class_name StaffGen
extends RefCounted



const CIVIL_NAMES := [
	"Cole", "Hanna", "Pike", "Lorn", "Vesa", "Dean",
	"Mills", "Ortiz", "Quinn", "Tarn", "Bram", "Ede"
]

const CIVIL_ROLES := [
	"clerk", "analyst", "cleaner", "courier",
	"support", "intern", "admin", "tester"
]

const DECOY_NOTES := [
	"late three times this month",
	"vacation request denied",
	"productivity score below average",
	"no incidents on record",
	"transferred from another department",
	"complained about the new AI manager",
	"asked for a raise, ignored",
	"training module not completed"
]

const HIGH := {
	"crypto": [
		"major: applied mathematics",
		"won a regional puzzle contest",
		"ran unlicensed math tutoring"
	],
	"encryption": [
		"certified in network security",
		"major: information security",
		"reported a security hole, was ignored"
	],
	"recon": [
		"knew every street route by heart",
		"ran a local news blog",
		"tracked shipments by hand"
	],
	"hygiene": [
		"no personal accounts on record",
		"pays in cash only",
		"changes address every year"
	],
}

const LOW := {
	"crypto": [
		"failed the math entrance exam",
		"needed help with a basic login"
	],
	"encryption": [
		"reused one password everywhere",
		"fell for a phishing test twice"
	],
	"recon": [
		"got lost on a delivery route twice",
		"never reads the notices"
	],
	"hygiene": [
		"posts photos from work",
		"logs in from public terminals"
	],
}

const TRAITS := {
	"paranoia": [
		"filed 3 complaints about being followed",
		"asked to cover all cameras in the office"
	],
	"reckless": [
		"finished the quarterly report overnight, nobody checked it",
		"once pushed to production on a Friday evening"
	],
	"perfectionist": [
		"rewrote the same report four times",
		"missed a deadline to fix a typo in a footnote"
	],
	"loner": [
		"eats lunch alone, colleagues don't remember the name",
		"has not spoken to a coworker in months"
	],
	"idealist": [
		"handed out leaflets about digital rights at work",
		"signed every petition against the AI rollout"
	],
	"hustler": [
		"runs three side jobs and answers emails instantly",
		"asked for an advance three months in a row"
	],
	"insider": [
		"spent six years at an AI vendor and knows its dashboards",
		"still asks for written approval before every step"
	],
	"stoic": [
		"went through three layoffs without a single complaint",
		"never answers anything on the first day"
	],
	"gambler": [
		"runs the break-room betting pool every week",
		"either finishes in an hour or misses the deadline"
	],
	"archivist": [
		"keeps printed copies of everything since 2019",
		"has a folder named 'just in case' on every shared drive"
	],
	"cool_head": [
		"stayed calm through the breach drill and the real breach",
		"told the auditor he had 'seen worse'"
	],
	"charmer": [
		"knows everyone in the building by first name",
		"invited half the office to a party nobody asked for"
	],
	"shadow": [
		"hard to find after lunch, every day",
		"badge logs show long gaps nobody ever asked about"
	],
	"fixer": [
		"always knows a guy for everything",
		"somehow gets lucky with every vendor he calls"
	],
}


static func build(title: String, person: Recruit) -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var names: Array = CIVIL_NAMES.duplicate()
	names.shuffle()

	var count := rng.randi_range(4, 6)
	var person_slot := rng.randi_range(0, count - 1) if person != null else -1
	var base_id := rng.randi_range(100, 190)

	var lines := PackedStringArray()
	var notes := PackedStringArray()

	lines.append("%s / STAFF" % title)
	lines.append("ID      NAME      ROLE      STATUS")
	lines.append("")

	for i in count:
		var eid := "E-%d" % (base_id + i * 3)
		var is_person := i == person_slot
		var who := person.display_name if is_person else str(names[i])
		var role := str(CIVIL_ROLES[rng.randi() % CIVIL_ROLES.size()])
		var status := "dismissed" if (is_person or rng.randf() < 0.4) else "active"

		lines.append("%-7s %-9s %-9s %s" % [eid, who, role, status])

		if is_person:
			for hint in _hints(person, rng):
				notes.append("%s: %s" % [eid, hint])
		else:
			var decoys := rng.randi_range(0, 2)
			for k in decoys:
				notes.append("%s: %s" % [eid, _pick(DECOY_NOTES, rng)])

	if not notes.is_empty():
		lines.append("")
		lines.append("NOTES:")
		lines.append_array(notes)

	return "\n".join(lines)


static func _hints(p: Recruit, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []

	var hi_key := ""
	var hi := -1
	var lo_key := ""
	var lo := 99

	for key in Recruit.STAT_KEYS:
		var v := p.get_stat(key)

		if v > hi:
			hi = v
			hi_key = key

		if v < lo:
			lo = v
			lo_key = key

	out.append(_pick(HIGH[hi_key], rng))

	if lo_key != hi_key:
		out.append(_pick(LOW[lo_key], rng))

	for t in p.traits:
		if TRAITS.has(t):
			out.append(_pick(TRAITS[t], rng))

	return out


static func _pick(options: Array, rng: RandomNumberGenerator) -> String:
	return str(options[rng.randi() % options.size()])
