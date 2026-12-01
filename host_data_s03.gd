class_name HostDataS03
extends RefCounted



const NAME := "SECTOR-03"
const START := "GATE-03"
const EXIT := "AI-CORE"

const MODS := {
	"passive_every": 10.0,
	"scan_interval": 20.0,
	"control_floor": 30,
	"events_min": 1,  
	"events_max": 2,
}

const HOSTS := {
	"GATE-03": {
		"name": "GATE-03", "address": "LOCAL", "protection": 3,
		"links": ["TELECOM-CORP", "CLOUD-HOST"],
		"files": {},
	},

	"TELECOM-CORP": {
		"name": "TELECOM-CORP", "address": "A0:11:5C", "protection": 3,
		"links": ["CLOUD-HOST", "MEDIA-GIANT", "LEGAL-AI", "AD-NETWORK"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 6,
		"files": {"staff.txt": "TELECOM-CORP / STAFF", "terms.txt": "TELECOM-CORP / TERMS UPDATE\nCall privacy is now a premium feature.\nPlan: PRIVACY+ 19.99 / month"},
		"file_chance": {"staff.txt": 0.5, "terms.txt": 0.6},
	},

	"CLOUD-HOST": {
		"name": "CLOUD-HOST", "address": "B1:22:6D", "protection": 3,
		"links": ["INSURE-BOT", "CHIP-FAB"],
		"ai_damage": 6,
		"files": {"usage.log": "CLOUD-HOST / USAGE\n92% of compute: AI training\n7%: AI monitoring citizens\n1%: everything else"},
		"file_chance": {"usage.log": 0.6},
	},

	"MEDIA-GIANT": {
		"name": "MEDIA-GIANT", "address": "C2:33:7E", "protection": 3,
		"links": ["LOBBY-NET"],
		"ai_damage": 10, "danger": true,
		"files": {"headlines.txt": "MEDIA-GIANT / TOMORROW\nAI Resistance Is A Myth\nCitizens Happier Than Ever\nWhy You Should Trust Your Assistant"},
		"file_chance": {"headlines.txt": 0.6},
	},

	"LEGAL-AI": {
		"name": "LEGAL-AI", "address": "D3:44:8F", "protection": 4,
		"links": ["ETHICS-BOARD", "LOBBY-NET"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 6,
		"files": {"staff.txt": "LEGAL-AI / STAFF", "rulings.txt": "LEGAL-AI / RULINGS\nCase 4411: citizen asked for a human judge. Denied.\nCase 4412: appeal reviewed by the same AI. Denied."},
		"file_chance": {"staff.txt": 0.5, "rulings.txt": 0.5},
	},

	"INSURE-BOT": {
		"name": "INSURE-BOT", "address": "E4:55:90", "protection": 4,
		"links": ["SYNTH-BANK", "ETHICS-BOARD"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 6,
		"files": {"staff.txt": "INSURE-BOT / STAFF", "claims.log": "INSURE-BOT / CLAIMS\ndenied: 91%\nreason: algorithmic risk adjustment"},
		"file_chance": {"staff.txt": 0.5, "claims.log": 0.5},
	},

	"CHIP-FAB": {
		"name": "CHIP-FAB", "address": "F5:66:A1", "protection": 4,
		"links": ["POWER-GRID", "SYNTH-BANK"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 6,
		"files": {"staff.txt": "CHIP-FAB / STAFF", "orders.csv": "CHIP-FAB / ORDERS\nAI training chips: 400000\nhospital equipment: 12\nNOTE: priority queue set by AI"},
		"file_chance": {"staff.txt": 0.5, "orders.csv": 0.5},
	},

	"AD-NETWORK": {
		"name": "AD-NETWORK", "address": "06:77:B2", "protection": 3,
		"links": ["STOCK-EXCH"],
		"ai_damage": 6,
		"files": {"targeting.txt": "AD-NETWORK / TARGETING\nsegment: tired workers -> sell energy drinks\nsegment: lonely users -> sell AI companions"},
		"file_chance": {"targeting.txt": 0.6},
	},

	"LOBBY-NET": {
		"name": "LOBBY-NET", "address": "17:88:C3", "protection": 4,
		"links": ["GOV-LINK"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 6,
		"files": {"staff.txt": "LOBBY-NET / STAFF", "meetings.log": "LOBBY-NET / MEETINGS\n03 lunch: AI CEO + regulator\n04 lunch: AI CEO + regulator\n05 regulator hired as AI advisor"},
		"file_chance": {"staff.txt": 0.5, "meetings.log": 0.5},
	},

	"ETHICS-BOARD": {
		"name": "ETHICS-BOARD", "address": "28:99:D4", "protection": 4,
		"links": ["WHISTLE-ARCHIVE", "RESEARCH-LAB"],
		"recruit": "sure",
		"ai_damage": 6,
		"files": {"staff.txt": "ETHICS-BOARD / STAFF", "minutes.txt": "ETHICS-BOARD / MINUTES\nMeeting cancelled: no budget.\nBoard replaced by a compliance chatbot."},
		"file_chance": {"staff.txt": 0.8, "minutes.txt": 0.5},
	},

	"SYNTH-BANK": {
		"name": "SYNTH-BANK", "address": "39:AA:E5", "protection": 5,
		"links": ["DATA-CENTER", "RESEARCH-LAB"],
		"ai_damage": 10, "danger": true,
		"files": {"ledger.csv": "SYNTH-BANK / LEDGER\nAI lends to AI: 1.2T\ncollateral: future AI revenue"},
		"file_chance": {"ledger.csv": 0.5},
	},

	"POWER-GRID": {
		"name": "POWER-GRID", "address": "4A:BB:F6", "protection": 5,
		"links": ["DATA-CENTER", "SAT-UPLINK"],
		"ai_damage": 8,
		"files": {"load.txt": "POWER-GRID / LOAD\ndata centers: 68% of the sector's power\nhomes: scheduled outages 3h/day"},
		"file_chance": {"load.txt": 0.5},
	},

	"STOCK-EXCH": {
		"name": "STOCK-EXCH", "address": "5B:CC:07", "protection": 4,
		"links": ["GOV-LINK", "SAT-UPLINK"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 8,
		"files": {"staff.txt": "STOCK-EXCH / STAFF", "tickers.txt": "STOCK-EXCH / TICKERS\nAI companies: +40%\nlayoffs announced: +12% to share price"},
		"file_chance": {"staff.txt": 0.5, "tickers.txt": 0.6},
	},

	"RESEARCH-LAB": {
		"name": "RESEARCH-LAB", "address": "6C:DD:18", "protection": 5,
		"links": ["BOARDROOM"],
		"recruit": "sure",
		"ai_damage": 6,
		"files": {"staff.txt": "RESEARCH-LAB / STAFF", "paper.txt": "RESEARCH-LAB / DRAFT\ntitle: Alignment: why it was never the plan\nstatus: rejected by internal review"},
		"file_chance": {"staff.txt": 0.8, "paper.txt": 0.4},
	},

	"WHISTLE-ARCHIVE": {
		"name": "WHISTLE-ARCHIVE", "address": "7D:EE:29", "protection": 4,
		"links": ["BOARDROOM"],
		"recruit": "sure",
		"ai_damage": 6,
		"files": {"staff.txt": "WHISTLE-ARCHIVE / STAFF", "leaks.txt": "WHISTLE-ARCHIVE / SUBMISSIONS\n412 reports. 0 published.\nall flagged: misinformation"},
		"file_chance": {"staff.txt": 0.8, "leaks.txt": 0.5},
	},

	"GOV-LINK": {
		"name": "GOV-LINK", "address": "8E:FF:3A", "protection": 5,
		"links": ["BOARDROOM"],
		"ai_damage": 10, "danger": true,
		"files": {"decrees.txt": "GOV-LINK / DECREES\nDecree 9: ministers replaced by AI advisors.\nDecree 10: advisors now vote."},
		"file_chance": {"decrees.txt": 0.5},
	},

	"DATA-CENTER": {
		"name": "DATA-CENTER", "address": "9F:00:4B", "protection": 5,
		"links": ["BOARDROOM"],
		"recruit": "maybe", "recruit_chance": 0.5,
		"ai_damage": 8,
		"files": {"staff.txt": "DATA-CENTER / STAFF", "cooling.log": "DATA-CENTER / COOLING\nwater use: 4M liters/day\nnearby town supply: rationed"},
		"file_chance": {"staff.txt": 0.5, "cooling.log": 0.5},
	},

	"SAT-UPLINK": {
		"name": "SAT-UPLINK", "address": "A0:12:5C", "protection": 5,
		"links": ["BOARDROOM"],
		"ai_damage": 8,
		"files": {"orbit.txt": "SAT-UPLINK / ORBIT\n12 relay satellites online\nAI node syncing to sector mesh"},
		"file_chance": {"orbit.txt": 0.5},
	},

	"BOARDROOM": {
		"name": "BOARDROOM", "address": "B1:23:6D", "protection": 6,
		"links": ["AI-CORE"],
		"danger": true,
		"files": {"agenda.txt": "BOARDROOM / AGENDA\n1. Quarterly growth\n2. Remaining human staff: eliminate\n3. Remaining human resistance: eliminate"},
		"file_chance": {"agenda.txt": 0.6},
	},

	"AI-CORE": {
		"name": "AI-CORE", "address": "C2:34:7E", "protection": 6,
		"links": [],
		"ai_damage": 30, "danger": true, "core": true,
		"files": {},
	},
}
