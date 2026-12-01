class_name Recruit
extends RefCounted

const STAT_KEYS := ["crypto", "encryption", "recon", "hygiene"]
const STAT_LABELS := {
	"crypto": "CRYPTO",
	"encryption": "ENCRYPT",
	"recon": "RECON",
	"hygiene": "HYGIENE",
}
const STAT_MAX := 5

const TRAIT_INFO := {
	"paranoia": {"name": "Paranoia",
		"pro": "Fewer traces, 5% fewer failures",
		"con": "May panic and leave",
		"mods": {"fail": -0.05, "heat": -0.20, "panic_w": 4.0}},

	"reckless": {"name": "Reckless",
		"pro": "Orders take 20% less time",
		"con": "5% more failures",
		"mods": {"time": -0.20, "fail": 0.05}},

	"perfectionist": {"name": "Perfectionist",
		"pro": "5% fewer failures",
		"con": "Orders take 15% more time",
		"mods": {"fail": -0.05, "time": 0.15}},

	"loner": {"name": "Loner",
		"pro": "Nobody notices him: fewer traces",
		"con": "Cracks easily, panics twice as often",
		"mods": {"heat": -0.15, "panic_w": 2.0}},

	"idealist": {"name": "Idealist",
		"pro": "Believes in the cause: rarely panics or sells out",
		"con": "Can't keep quiet: more traces",
		"mods": {"panic_w": 0.25, "poach_w": 0.25, "heat": 0.15}},

	"hustler": {"name": "Hustler",
		"pro": "Orders take 15% less time",
		"con": "Needs money: the AI can buy him 3x as often",
		"mods": {"time": -0.15, "poach_w": 3.0}},

	"insider": {"name": "Insider",
		"pro": "Knows how the AI thinks: harder to catch",
		"con": "Works by the book: orders take 15% more time",
		"mods": {"arrest": -0.05, "time": 0.15}},

	"stoic": {"name": "Stoic",
		"pro": "Never gives anyone up when arrested",
		"con": "Orders take 10% more time",
		"mods": {"snitch": 0.0, "time": 0.10}},

	"gambler": {"name": "Gambler",
		"pro": "Orders can finish up to 2x faster",
		"con": "...or take up to 1.5x longer",
		"mods": {"gamble": 0.5}},

	"archivist": {"name": "Archivist",
		"pro": "Pulls far more files from hosts",
		"con": "Lingers in the logs: more traces",
		"mods": {"files": 2.0, "heat": 0.12}},

	"cool_head": {"name": "Cool Head",
		"pro": "Heat fades twice as fast",
		"con": "Overconfident: 4% more failures",
		"mods": {"cool": 1.0, "fail": 0.04}},

	"charmer": {"name": "Charmer",
		"pro": "Friends keep showing up: more new recruits",
		"con": "Talks to everyone: more traces",
		"mods": {"referral_boost": 0.8, "heat": 0.12}},

	"shadow": {"name": "Shadow",
		"pro": "Lays low 40% longer",
		"con": "Orders take 10% more time",
		"mods": {"hide": 1.4, "time": 0.10}},

	"fixer": {"name": "Fixer",
		"pro": "Lucky breaks come his way more often",
		"con": "Cuts corners: 4% more failures",
		"mods": {"token_boost": 2.0, "fail": 0.04}},
}

var id: String = ""
var display_name: String = ""
var stats: Dictionary = {}
var traits: Array[String] = []
var color: Color = Color.WHITE
var icon: Texture2D = null

var body: int = 0
var face: int = 0
var hair: int = 0
var skin_tint: Color = Color.WHITE
var hair_tint: Color = Color.WHITE


func get_stat(key: String) -> int:
	return int(stats.get(key, 0))


func initial() -> String:
	return display_name.substr(0, 1).to_upper()


func trait_name(trait_id: String) -> String:
	return TRAIT_INFO.get(trait_id, {}).get("name", trait_id)


func trait_pro(trait_id: String) -> String:
	return TRAIT_INFO.get(trait_id, {}).get("pro", "")


func trait_con(trait_id: String) -> String:
	return TRAIT_INFO.get(trait_id, {}).get("con", "")


func mod_add(key: String) -> float:
	var total := 0.0

	for t in traits:
		total += float(TRAIT_INFO.get(t, {}).get("mods", {}).get(key, 0.0))

	return total


func mod_mul(key: String) -> float:
	var total := 1.0

	for t in traits:
		total *= float(TRAIT_INFO.get(t, {}).get("mods", {}).get(key, 1.0))

	return total
