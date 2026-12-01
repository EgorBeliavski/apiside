class_name HostData
extends RefCounted

enum Stage { UNKNOWN, CONNECTED, CRACKED, DESTROYED }
enum Action { CONNECT, CRACK, FILES, DESTROY, RECRUIT }

const START_HOST := "HOME"

const ACTION_STAT := {
	Action.CONNECT: "crypto",
	Action.CRACK: "encryption",
	Action.FILES: "recon",
	Action.DESTROY: "encryption",
	Action.RECRUIT: "recon",
}

const ACTION_BASE_TIME := {
	Action.CONNECT: 20.0,
	Action.CRACK: 20.0,
	Action.FILES: 10.0,
	Action.DESTROY: 30.0,
	Action.RECRUIT: 15.0,
}

const ACTION_NAME := {
	Action.CONNECT: "connect",
	Action.CRACK: "crack",
	Action.FILES: "files",
	Action.DESTROY: "destroy",
	Action.RECRUIT: "recruit",
}

const DESTROY_TRACE := 20        
const FILE_RECON_BONUS := 0.1   
const FILE_CHANCE_MAX := 0.95
const MAX_PROTECTION := 7       


const HOSTS := {
	"HOME": {
		"name": "HOME",
		"address": "LOCAL",
		"protection": 0,
		"links": ["LAUNDROMAT"],
		"files": {},
	},

	"LAUNDROMAT": {
		"name": "LAUNDROMAT",
		"address": "3B:8D:42",
		"protection": 1,
		"links": ["LIBRARY"],
		"files": {
			"staff.txt": """CITY LAUNDRY No.4 / STAFF
ID      NAME    SHIFT   STATUS

-- DISMISSED --
S-007   Lind    day     dismissed
S-009   Marek   day     dismissed
S-011   Hale    night   dismissed

-- ACTIVE --
S-002   Orlov   night   technician
S-004   Voss    day     cashier
S-005   Dane    day     delivery

INTERNAL NOTE:
Orlov requested a private contact channel.
Contact reference: BRANDT / WAREHOUSE""",
		},
	},

	"LIBRARY": {
		"name": "LIBRARY",
		"address": "9D:21:7B",
		"protection": 1,
		"links": ["FORUM"],
		"files": {
			"notice.txt": """CITY LIBRARY / NOTICE

HOURS 09-22
NETWORK SCORE BELOW 40 = HOME LINE SUSPENDED
KIOSK 3 STAYS OPEN 24H FOR GUEST ACCESS""",
			"kiosk.log": """LIBRARY / KIOSK 3 / SESSIONS

04 23:58-03:41  GUEST-102  anonymous
05 23:57-03:12  GUEST-102  anonymous
06 23:58-00:21  GUEST-108  news-feed
06 23:59-03:30  GUEST-102  anonymous
07 23:58-02:55  GUEST-102  anonymous""",
		},
	},

	"FORUM": {
		"name": "FORUM",
		"address": "4C:77:0A",
		"protection": 2,
		"links": ["DISPATCH"],
		"files": {
			"users.txt": """FREE FORUM / ACTIVE USERS

mox    seen 08 01:10   home
tern   seen 07 22:40   home
null   seen 08 03:15   kiosk""",
			"system.log": """FORUM SYSTEM LOG

08 01:10  moderation filter updated
08 02:44  anonymous session opened
08 03:15  user null requested archive access
08 03:17  request denied""",
		},
	},

	"DISPATCH": {
		"name": "DISPATCH",
		"address": "E2:19:53",
		"protection": 2,
		"links": ["WAREHOUSE"],
		"files": {
			"routes.txt": """CITY DISPATCH / ROUTE SUMMARY

WAREHOUSE TRANSFERS
Route 12: regular supply
Route 14: restricted cargo
Route 19: manual override required

LAST MANUAL OVERRIDE:
Operator: BRANDT
Destination: WAREHOUSE
Status: archived""",
		},
	},

	"WAREHOUSE": {
		"name": "WAREHOUSE",
		"address": "6A:BC:31",
		"protection": 2,
		"links": ["DISTRICT-GATE"],
		"files": {
			"staff.txt": """CENTRAL WAREHOUSE / STAFF

ID       NAME       STATUS
W-014    Brandt     terminated
W-021    Keller     active
W-033    Novak      active

ARCHIVED PERSONNEL NOTE:
Brandt was dismissed after refusing an automated
inventory correction.

CONTACT:
Orlov / private channel

ACCESS:
Old employee credentials remain in archive.""",
			"inventory.log": """WAREHOUSE / INVENTORY LOG

08 01:14  route 12 received
08 01:22  route 14 delayed
08 02:03  manual correction by BRANDT
08 02:04  correction rejected
08 02:05  operator access revoked""",
		},
	},

	"DISTRICT-GATE": {
		"name": "DISTRICT-GATE",
		"address": "F0:33:8E",
		"protection": 3,
		"links": [],
		"files": {
			"gate.log": """SECTOR-01 / DISTRICT GATE

SECURITY NOTICE:
Unauthorized network activity detected.

PERSONNEL TRANSFER:
KENT
Status: detained
Destination: CENTRAL PROCESSING

Further information restricted.""",
		},
	},
}
