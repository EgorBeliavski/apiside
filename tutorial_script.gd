class_name TutorialScript

const ELLIOT := [
	{"say": "Yo! Glad you actually showed up."},
	{"say": "Remember you asked what I do? Well, time I showed you."},
	{"say": "We're talking here 'cause this messenger ain't hooked to the city network. No AI reading over our shoulders."},
	{"say": "Or so I hope. Fingers crossed, I guess."},
	{"say": "Anyway. I've been looking for people who can actually change shit around here."},
	{"say": "Smart people. People who don't just swallow whatever the system feeds 'em."},
	{"say": "Found a few good candidates. You're gonna like 'em."},
	{"say": "Plan's simple: get 'em together, build a team. People who've got each other's backs and get shit done."},
	{"say": "Problem is, finding 'em ain't easy. Their info's scattered all over the damn network."},
	{"say": "And that's where you come in. I need someone I can trust to help me dig 'em up."},
	{"say": "So? You in or what?"},
	{"ask": ["Sounds interesting.", "What exactly are we doing?"]},

	{"say": "Good. I'll walk you through it, don't sweat."},
	{"say": "The city's got one giant network. Cameras, shops, buses, all of it."},
	{"say": "And we can poke at that stuff remotely through the terminal."},
	{"say": "First thing: connect to a device. Every host has an address, like a street address but digital."},
	{"say": "The 'connect' command hooks you up to a host by that address."},
	{"say": "See that laundromat on your network map? We're starting there."},
	{"say": "Got its address already. Type 'connect 3B:8D:42' and you're in."},

	{"say": "Nice. But being connected ain't the same as having access to the data."},
	{"say": "Most devices are locked down. We gotta get past their security first."},
	{"say": "That's what 'hack' is for. It tries to break through the host's protection."},
	{"say": "It ain't gonna do it for you though. You'll have to beat the security checks yourself."},
	{"say": "Quick rundown first, 'cause it gets ugly fast."},
	{"say": "Every host has two checks. FIREWALL first, then DECRYPT."},
	{"say": "A wall of garbage symbols starts scrolling. Every few seconds a real code shows up in the middle, between arrows."},
	{"say": "Type that code exactly and hit Enter. Caps don't matter."},
	{"say": "You get a few seconds per code. FIREWALL throws as many codes as the host's PROTECTION number. DECRYPT is just one."},
	{"say": "Higher PROTECTION means longer codes and less time. You can see it right after you connect."},
	{"say": "Type it wrong or let the timer run out and the screen flashes red. And TRACE goes up."},
	{"say": "TRACE is the AI getting a lock on you. It's in the header of the stream, keep an eye on it."},
	{"say": "TRACE hits 100% and the whole sector locks down. Terminal dead, game over. Don't let it get there."},
	{"say": "Go on, type 'hack'. I'll be here."},
	{"wait": "hacked:LAUNDROMAT"},

	{"say": "Hell yeah, that's what I'm talking about! Laundromat's ours."},
	{"say": "Now what do we do with the access? We dig for useful shit, obviously."},
	{"say": "The 'dump' command pulls files off a hacked host."},
	{"say": "Employee records, reports, whatever. Anything that helps us find our people."},
	{"say": "Let's see what the laundromat's hiding. Type 'dump LAUNDROMAT staff.txt'."},
	{"wait": "cmd:dump"},

	{"say": "Alright, check that file out. Six people. Three got fired, three still work there."},
	{"say": "Five of 'em are just regular folks. Cleaners, cashiers, whatever. Useless for us."},
	{"say": "But one guy ain't like the others. Look at his contact line."},
	{"say": "It leads to the city library. Weird thing for a laundromat worker to have, right?"},
	{"say": "Let's follow it. But the library ain't on our map yet."},

	{"say": "Hosts that sit next to one we already cracked show up with the 'scan' command."},
	{"say": "Type 'scan'."},
	{"wait": "cmd:scan"},

	{"say": "See the library? Connect to it the same way as before. Then hack it."},
	{"wait": "hacked:LIBRARY"},

	{"say": "Good, you're getting the hang of this. Dump whatever they've got."},
	{"wait": "dump:LIBRARY"},
	{"say": "Huh. Guest terminal logs. Our guy keeps logging into some underground forum from here."},
	{"say": "Makes sense, he can't do that from home. AI would flag him in a minute."},
	{"say": "Scan again and hit that forum. It's tougher than what we've done so far. Take your time."},
	{"wait": "hacked:FORUM"},

	{"say": "Damn, that's him. He just said he's in."},
	{"say": "Told you, smart people. Looks like we've got our first teammate."},
	{"emit": "join:orlov"},

	{"say": "See that panel at the bottom of your screen? That's where you'll keep track of your crew."},
	{"say": "Tap a person's name to see their stats. You'll only see their name and skills there."},
	{"say": "You can't see someone's stats before they join. Gotta take a chance sometimes."},
	{"say": "Your team can have up to five people besides you. So choose wisely."},

	{"say": "Everyone has four skill ratings. They determine how useful someone is in the field."},
	{"say": "CRYPTOGRAPHY determines how quickly someone can crack passwords and access codes."},
	{"say": "ENCRYPTION helps deal with advanced encryption and security systems."},
	{"say": "RECON helps find potential recruits and spot incoming threats."},
	{"say": "DIGITAL HYGIENE determines how carefully someone operates online. Better hygiene means leaving fewer traces and having a lower chance of getting caught."},
	{"say": "The ratings go from 0 to 5. Higher is better."},
	{"say": "Your first two recruits are pretty balanced. They've got 3 in every skill."},
	{"say": "Don't expect everyone else to be like that. Some people are great at one thing and terrible at another."},

	{"say": "Oh, and one more thing. Your new teammate will message you in a bit."},
	{"say": "Better check your messenger when that happens. You should get to know the people you're working with."},
	{"say": "Alright, that's enough for now. We've got more people to find."},

	{"say": "Alright, one recruit ain't a team. Time to find more."},
	{"say": "Orlov left a trail on that forum. Names, nicknames, who talks to who."},
	{"say": "Dump the forum and read what he wrote."},
	{"wait": "dump:FORUM"},

	{"say": "There. A trucker named Brandt. Drove for the warehouse till they swapped half the drivers for automated rigs."},
	{"say": "Orlov vouches for him. That's good enough for me."},
	{"say": "But the warehouse is buried deep. Every truck in the district gets routed through the dispatch office first."},
	{"say": "Scan, connect, hack DISPATCH. It's tougher than the forum, so take your time."},
	{"wait": "hacked:DISPATCH"},

	{"say": "Nice. Dispatch is ours. And that's more useful than it sounds."},
	{"say": "Here's the thing. The terminal ain't the only way to get work done."},
	{"say": "Dispatch hands out jobs. Shifts, routes, errands. Now we can hand out ours."},
	{"say": "Your people can do things you can't, and they do 'em while you're busy."},
	{"say": "Open the chat with Orlov and hit ASSIGN ORDER."},
	{"say": "Every order has a duration, a risk, and a skill that matters most. Send him to pull files from DISPATCH."},
	{"wait": "order_complete:ORLOV:DISPATCH"},

	{"say": "Good. While someone's out on an order, he can't take another one. Pick your jobs carefully."},
	{"say": "Everyone on your team can do this. Better stats, better odds."},

	{"say": "Orlov's back. Got a location. Brandt's holed up at the warehouse."},
	{"say": "It's on your map now. Scan, connect, hack. Security's tighter there, so take your time."},
	{"wait": "hacked:WAREHOUSE"},
	{"emit": "join:brandt"},
	{"wait": "recruited:brandt"},

	{"say": "That's Brandt. Two people. You're not some guy with a laptop anymore."},
	{"say": "Now listen close. Everything we do leaves heat. On hosts and on people."},
	{"say": "The AI doesn't watch everything. It picks one target at a time and goes after it."},
	{"say": "If someone on your team is good at RECON, you get a warning first. Higher RECON, more detail."},
	{"say": "I'll show you what that looks like. Watch your messenger.", "delay": 2.0},
	{"emit": "ai_demo"},
	{"say": "There. The AI just picked one of your people. Open their chat, the warning's in the orders panel."},
	{"say": "Hit LAY LOW. They go dark and the AI loses them. But they can't take orders while hiding."},
	{"say": "If the AI goes for a host instead, pull back everyone working there. PULL BACK drops their order."},
	{"say": "Don't, and they get caught, or the host gets sealed for a while."},
	{"wait": "ai_focus_resolved"},
	{"say": "That was a rehearsal. Next time it's for real."},
	{"say": "Spread the work around. The more one person does, the hotter they get."},

	{"say": "One last job for today. DISTRICT-GATE."},
	{"say": "That's the AI's filter for the whole sector. Every packet leaving the district goes through it."},
	{"say": "Crack it and we see what's beyond SECTOR-01. And I really wanna see that."},
	{"say": "It's the hardest thing you've touched so far. Keep an eye on TRACE. Scan, connect, hack. I'll be right here."},
	{"wait": "hacked:DISTRICT-GATE"},

	{"say": "Got it. You're in."},
	{"say": "Wait.", "delay": 1.5},
	{"say": "Network just spiked. Way past anything we've seen.", "delay": 1.5},
	{"say": "Hold on.", "delay": 1.0},
	{"say": "Someone's at my door.", "delay": 1.5},
	{"say": "Shit. Shit, they're early.", "delay": 1.0},
	{"say": "Listen. That's how it works. It doesn't hit you, it hits whoever's easiest to find.", "delay": 1.2},
	{"say": "Don't come looking for me. And if I message again, it won't be me.", "delay": 1.2},
	{"say": "You've got Orlov and Brandt. They're good. Keep 'em alive.", "delay": 1.2},
	{"say": "The gate was a trap. They've been waiting for someone to", "delay": 1.5},
	{"ask": ["Elliot?"]},

	{"offline": true},
	{"emit": "tutorial_complete"},
]


const ORLOV := [
	{"say": "Hey. Elliot says you're the one running this."}
]

const CHATS := {
	"ORLOV": ORLOV
}
