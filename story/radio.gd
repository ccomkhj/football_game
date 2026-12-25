class_name Radio
extends RefCounted
## Roof Radio. Juno Baek talks through every match, and never says the same thing twice in one afternoon.
const LINES := {
	"kickoff": [
		"This is Roof Radio! It's {us} against {them}, and I've got a new battery!",
		"We're off! Some of you are listening. I know, because I asked at the bus stop.",
		"Good afternoon, ships at sea. {us} are in {colour}. {them} are in trouble. I hope.",
		"And they've kicked it. That's how you start. I've been reading up.",
		"If you can hear this, wave at the launderette.",
		"Welcome to the football. If you wanted the weather, look up.",
	],
	"goal_us": [
		"{scorer}! {scorer}! I've dropped my SANDWICH!",
		"It's in! IT'S IN! {scorer}! Somebody tell the lighthouse!",
		"GOAL! Oh, the whole roof's shaking! That's machine four, actually, but STILL!",
		"{scorer} scores and I've just shouted down a chimney!",
		"That's what I'm TALKING about! It's literally what I'm talking about!",
		"{scorer}! Put it in the book! Comfort! PUT IT IN THE BOOK!",
		"Yes! YES! I'm standing on the vent! It's very hot! I don't CARE!",
	],
	"goal_them": [
		"They've scored. We don't have to talk about it.",
		"Oh no. Well. I'm going to put some music on. ...I haven't got any music.",
		"{them} have scored. Turn it down if there are children listening.",
		"That's a goal, but for the wrong people.",
		"I'm told it was a very good goal. I was looking at a pigeon.",
		"Right. Nobody panic. I'll do that for everyone.",
	],
	"save_us": [
		"Saved! With his HAND! Which is allowed, for him!",
		"What a stop! He's all arms, that boy, he's a deckchair!",
		"Kept out! Somebody buy that keeper a bun!",
		"Oh, he's got down to that like he'd dropped his keys!",
	],
	"save_them": [
		"Their keeper's saved it. I'd like to know who invited him.",
		"So close! I'd already written it down!",
		"Saved. I'm crossing out a very nice sentence.",
		"He's got a hand to it. Rude.",
	],
	"post": [
		"OFF THE POST! I heard that from HERE!",
		"The woodwork! I felt that in my fillings!",
		"It's hit the frame! It's still ringing! Can you hear that? That's REAL!",
	],
	"offside": [
		"Flag's up. The goose will tell you it saw that. The goose did not see that.",
		"Offside, they say. The Linesman's furious with everybody.",
		"Offside! I've had it explained to me twice. I nod.",
		"Offside. It's when you're too good too early.",
	],
	"goose": [
		"That was the goose. Play on.",
		"The Linesman has given something. Nobody's sure what. It's a throw-in.",
		"Honk, says the Linesman. The ball's in the car park.",
		"The goose would like a word with the referee. The referee's doing up his laces.",
	],
	"yellow": [
		"That's a yellow card, and that's grass stain. Comfort won't like either.",
		"Booked! He's doing the hands. They always do the hands.",
		"Yellow card. In the launderette that's a sixty-degree wash.",
	],
	"half_up": [
		"Half time and we're winning. Nobody touch anything. Nobody move.",
		"Half time! We're ahead! I'm going to eat an orange and declare it.",
		"Forty-five down and we're in front. I'll be honest, I've only planned for losing.",
	],
	"half_level": [
		"Half time, all square. It's like a cliff, but sideways.",
		"Half time. Nobody's winning, which means nobody's losing, which is my nan's whole philosophy.",
		"Level at the break. Time for the shipping forecast: wet, then boats.",
	],
	"half_down": [
		"Half time. We're behind. It's only half, though. It's in the name.",
		"Half time and we're losing, but we're losing WELL.",
		"Behind at the break. The Eleven are singing louder. It's how they do sums.",
	],
	"late_up": [
		"Ten to go and we're ahead and I can't feel my hands!",
		"Please blow the whistle. Please. I've got homework.",
		"Hold on. Hold on, hold on, hold on. That's my commentary now.",
	],
	"late_level": [
		"Ten to go! Anybody! Anybody at all!",
		"It's level and it's late. Somebody do something they'll never shut up about!",
		"One goal does it! I'm not fussy! It can go in off the goose!",
	],
	"late_down": [
		"Ten minutes left. I've seen it done. I've read about it being done.",
		"We need a goal. If you're listening in the ground, PUSH.",
		"It isn't over. I've looked at the clock and it says it isn't over.",
	],
	"quiet": [
		"Bit of a quiet spell. Hello to the baker, who's listening with flour on.",
		"Wim's looking at the grass. He's not looking at the match. He's looking at the GRASS.",
		"There's a lovely bit of passing going on. I don't know who by.",
		"For those just joining us: they're the ones in {colour}.",
		"We're hearing that the Linesman has found a chip. More on that as we get it.",
		"That's a lot of running. I get tired just saying it.",
		"The Eleven have started the song again. I'm leaving the window open.",
		"Comfort Osei is listening to this with a notebook. If you're chewing gum, swallow it.",
		"A gentleman has rung in to ask if it's always this loud. Yes, sir. It's a radio.",
		"Gus Marlow's rung up to say he isn't listening.",
	],
}

var said := {}
var rng := RandomNumberGenerator.new()
var words := {}
var since := 0.0 ## seconds since the last line
var late := false

func _init(seed_value: int, names: Dictionary) -> void:
	rng.seed = seed_value
	words = names

## A line for this moment, or "" if she has just been talking and it can wait.
func line(moment: String, more := {}) -> String:
	if moment == "quiet" and since < 14.0:
		return ""
	var fresh: Array = LINES[moment].filter(func(l: String) -> bool: return not said.has(l))
	if fresh.is_empty():
		return ""
	var pick: String = fresh[rng.randi() % fresh.size()]
	said[pick] = true
	since = 0.0
	return pick.format(words).format(more)
