class_name HostDataS02
extends RefCounted



const NAME := "SECTOR-02"
const START := "GATE-02"
const EXIT := "AI-NODE-02"

const HOSTS := {
	"GATE-02": {
		"name": "GATE-02", "address": "LOCAL", "protection": 1,
		"links": ["CAFE-WIFI", "METRO-NET"],
		"files": {},
	},

	"CAFE-WIFI": {
		"name": "CAFE-WIFI", "address": "1A:40:C2", "protection": 1,
		"links": ["METRO-NET", "NEWS-FEED", "CO-WORKING"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "CAFE-WIFI / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"METRO-NET": {
		"name": "METRO-NET", "address": "22:9B:07", "protection": 1,
		"links": ["CLINIC", "COURIER-NET", "CITY-CAMS"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "METRO-NET / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"NEWS-FEED": {
		"name": "NEWS-FEED", "address": "33:5E:A1", "protection": 2,
		"links": ["HYPE-EXPO"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "NEWS-FEED / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"CO-WORKING": {
		"name": "CO-WORKING", "address": "4D:12:F8", "protection": 1,
		"links": ["STARTUP-INC", "PROMPT-FARM"],
		"recruit": "sure",
		"ai_damage": 5,
		"files": {"staff.txt": "CO-WORKING / MEMBERS", "invoices.csv": "CO-WORKING / INVOICES\nDESK-12  PAID BY: AI-TRAINING LLC\nDESK-14  OVERDUE\nNOTE: memberships cancelled for low productivity score"},
		"file_chance": {"staff.txt": 0.8, "invoices.csv": 0.4},
	},

	"CLINIC": {
		"name": "CLINIC", "address": "5B:77:3D", "protection": 2,
		"links": ["SMART-HOME"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "CLINIC / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"COURIER-NET": {
		"name": "COURIER-NET", "address": "6C:08:E4", "protection": 2,
		"links": ["SMART-HOME", "BANK"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "COURIER-NET / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"CITY-CAMS": {
		"name": "CITY-CAMS", "address": "7E:A3:19", "protection": 3,
		"links": ["BANK"],
		"ai_damage": 12,
		"danger": true,
		"files": {"watchlist.txt": "CITY-CAMS / WATCHLIST\nsubjects tracked: 4120\nnew entries today: 38\ncriteria: unusual night activity, unregistered meetings"},
		"file_chance": {"watchlist.txt": 0.6},
	},

	"HYPE-EXPO": {
		"name": "HYPE-EXPO", "address": "8F:6D:50", "protection": 2,
		"links": ["STARTUP-INC", "UNIVERSITY"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "HYPE-EXPO / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"STARTUP-INC": {
		"name": "STARTUP-INC", "address": "90:2C:B7", "protection": 2,
		"links": ["SUPPORT-BOT", "VC-FUND"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "STARTUP-INC / TEAM"},
		"file_chance": {"staff.txt": 0.5},
	},

	"PROMPT-FARM": {
		"name": "PROMPT-FARM", "address": "A1:E9:46", "protection": 2,
		"links": ["SUPPORT-BOT", "DATA-LABEL"],
		"recruit": "sure",
		"ai_damage": 5,
		"files": {"staff.txt": "PROMPT-FARM / WORKERS", "quota.log": "PROMPT-FARM / DAILY QUOTA\nprompts per hour: 400\nworkers below quota are flagged\nflagged workers replaced by automation next quarter"},
		"file_chance": {"staff.txt": 0.8, "quota.log": 0.4},
	},

	"SMART-HOME": {
		"name": "SMART-HOME", "address": "B2:5F:8A", "protection": 2,
		"links": ["BANK", "VC-FUND"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "SMART-HOME / STAFF"},
		"file_chance": {"staff.txt": 0.5},
	},

	"BANK": {
		"name": "BANK", "address": "C3:D0:21", "protection": 3,
		"links": ["VC-FUND", "POLICE-DB"],
		"ai_damage": 8,
		"files": {"debts.csv": "BANK / OVERDUE\nsegment: dismissed workers  total: 18200\nauto-offer: AI subscription loan, rate 29%"},
		"file_chance": {"debts.csv": 0.6},
	},

	"UNIVERSITY": {
		"name": "UNIVERSITY", "address": "D4:73:BC", "protection": 3,
		"links": ["HR-PORTAL"],
		"recruit": "sure",
		"ai_damage": 5,
		"files": {"staff.txt": "UNIVERSITY / ALUMNI", "grades.csv": "UNIVERSITY / DEPARTMENT NOTICE\nCourse Critical Thinking removed from curriculum\nReason: low demand"},
		"file_chance": {"staff.txt": 0.7, "grades.csv": 0.4},
	},

	"SUPPORT-BOT": {
		"name": "SUPPORT-BOT", "address": "E5:1B:94", "protection": 2,
		"links": ["HR-PORTAL"],
		"recruit": "maybe", "recruit_chance": 0.55,
		"ai_damage": 5,
		"files": {"staff.txt": "SUPPORT / OPERATORS"},
		"file_chance": {"staff.txt": 0.5},
	},

	"DATA-LABEL": {
		"name": "DATA-LABEL", "address": "F6:EA:3C", "protection": 2,
		"links": ["HR-PORTAL"],
		"recruit": "sure",
		"ai_damage": 5,
		"files": {"staff.txt": "DATA-LABEL / LABELERS", "tasks.log": "DATA-LABEL / TASK LOG\nlabel: cat / not cat  x 40000\nlabel: is this person suspicious  x 9000\nNOTE: model accuracy 94%. Workers no longer needed."},
		"file_chance": {"staff.txt": 0.8, "tasks.log": 0.4},
	},

	"VC-FUND": {
		"name": "VC-FUND", "address": "07:98:D5", "protection": 4,
		"links": ["AI-NODE-02"],
		"ai_damage": 10,
		"files": {"portfolio.txt": "VC-FUND / PORTFOLIO\nPromptly AI  +400%\nSmartwash AI  +310%\nAI for AI  +90%\nNOTE: no product revenue in 3 quarters. Valuation up."},
		"file_chance": {"portfolio.txt": 0.5},
	},

	"POLICE-DB": {
		"name": "POLICE-DB", "address": "18:4E:60", "protection": 4,
		"links": ["AI-NODE-02"],
		"ai_damage": 12,
		"danger": true,
		"files": {"reports.txt": "POLICE-DB / REPORTS\nreport: citizen asked why repeatedly -> flagged as unstable\nreport: citizen met friends offline -> flagged as suspicious"},
		"file_chance": {"reports.txt": 0.5},
	},

	"HR-PORTAL": {
		"name": "HR-PORTAL", "address": "29:B7:F3", "protection": 3,
		"links": ["AI-NODE-02"],
		"recruit": "sure",
		"ai_damage": 5,
		"files": {"staff.txt": "HR-PORTAL / DISMISSED BY AI"},
		"file_chance": {"staff.txt": 0.8},
	},

	"AI-NODE-02": {
		"name": "AI-NODE-02", "address": "3A:0C:85", "protection": 4,
		"links": [],
		"ai_damage": 40,
		"danger": true,
		"files": {},
	},
}
