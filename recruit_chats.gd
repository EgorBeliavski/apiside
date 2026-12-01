class_name RecruitChats
extends RefCounted

const GREETINGS := [
	"Hey! Finally, something worth believing in.",
	"Well, this is either a great idea or a terrible mistake.",
	"Got your message. I'm curious where this goes.",
	"Didn't think anyone was still fighting back.",
	"Alright, count me in. Let's make some trouble.",
	"I hope you know what you're doing. Seriously.",
	"Nice to meet you. Things might actually get better.",
	"Another resistance group? Well, prove me wrong.",
	"Guess I've got nothing better to do. I'm in.",
	"Finally, a chance to do something that matters.",
	"Can't say I'm optimistic, but I'll give it a shot.",
	"Hey. Just tell me what needs to be done."
]


static func script_for(recruit: Recruit) -> Array:
	if recruit == null:
		return []

	return [
		{"say": GREETINGS.pick_random()}
	]
