class_name Plot
## The second plot: who owns the ground, and whether the town gets it back. The main one, about the night the lights went out, is in story.gd.
## In the first season these beats use the rounds that Act1 leaves free.
## A beat plays once, when its conditions hold. Conditions: season, round (at least), division (reached), paid (parts bought back), over (season finished), champion.
const PARTS: Array[Dictionary] = [
	{"title": "The gate and the tea hut", "cost": 15000},
	{"title": "The far stand", "cost": 35000},
	{"title": "The pitch", "cost": 70000},
	{"title": "The last brick", "cost": 120000},
]
const RENT := 1600 ## charged by Vane Estates for a home match while it owns every part

const BEATS: Array[Dictionary] = [
	{"id": "keys", "act": "Act one", "title": "The keys", "when": {"season": 1, "round": 0}, "scene": [
		["edith", "You got in, then. Push and lift. Everything here sticks. I'm Edith Marlow. I chair what's left of the committee, which is me."],
		["edith", "The mill closed three years ago. Then the bank, then the cinema. We have a bakery, a harbour, and this."],
		["edith", "One stand. A pitch with a slope. Eighteen people who work all day and still turn up at night."],
		["edith", "I'm not asking you to win everything. I'm asking you to give them somewhere to be on a Saturday."],
		["edith", "You've got the gate. Here are the rest. That one's the tea hut. That one, nobody knows."]]},
	{"id": "slope", "act": "Act one", "title": "The slope", "when": {"season": 1, "round": 7}, "scene": [
		["wim", "I do the grass. The grass does what it likes."],
		["wim", "See how the ball bobbles by the far post? That's {years} years of nobody spending a penny."],
		["wim", "Put money in the ground and you'll feel it under the ball. Better pitch, truer pass. For them as well, mind. Grass is fair."],
		["wim", "I've been keeping a bit back in the tea tin. Don't tell Comfort. She'll want a receipt."]],
		"gift": {"cash": 3000}},
	{"id": "priya", "act": "Act one", "title": "On the record", "when": {"season": 1, "round": 8}, "scene": [
		["priya", "Priya Raman, the Gazette. I'm the sports desk. I'm also the news desk and, on Thursdays, the horoscopes."],
		["priya", "My editor says nobody reads about a club at the bottom of division five. I say they would if somebody gave them a reason."],
		["priya", "So. On the record. What are you here to do?"]],
		"choice": [["We're going up. Write that down.", {"fans": 110}, "Oh, I'm writing it down. In very large letters."], ["We're going to work. Ask me in spring.", {"cash": 2500}, "Modest. A reader will like that. He's just rung about sponsoring the corner flags."]]},
	{"id": "vane", "act": "Act one", "title": "A man with a folder", "when": {"season": 1, "round": 4}, "scene": [
		["vane", "Charming. Truly. I can smell the onions."],
		["vane", "Harlow Vane. When the old club paid back all those tickets, it borrowed to do it. The bank sold me that loan last week. So the gate, the stand, the grass and the onions are, technically, mine."],
		["vane", "Sixty-four flats. River view. I'm not a monster, I'll name one of them after the club."],
		["vane", "You may buy it back, of course, piece by piece. People do love to try. Until then there is rent."],
		["vane", "Or take this. Twelve thousand, today. My name on the shirt, and we stay friends."]],
		"choice": [["Take the money.", {"cash": 12000, "fans": -140}, "Sensible. They'll boo for a month. They always stop."], ["Mind the gate on your way out. It sticks.", {"fans": 160}, "How very brave. I'll send the invoice."]]},
	{"id": "frost", "act": "Act one", "title": "Frost", "when": {"season": 1, "round": 10}, "scene": [
		["wim", "Ground was like iron this morning. I came down at five to put the covers on."],
		["wim", "They were already on. Forty people out here in the dark, with torches. Okoro had knocked on doors."],
		["wim", "{Years} years I've done this on my own. I didn't know what to do with my hands."]],
		"gift": {"fans": 60}},
	{"id": "letter", "act": "Act one", "title": "The other bid", "when": {"season": 1, "round": 12}, "scene": [
		["priya", "Off the record this time. Vane's got a date with the council. He says the club will fold before summer."],
		["priya", "He's telling them the crowds are gone. Four hundred on a good day."],
		["priya", "I can print that, or I can print a photograph of a full stand. I'd need a full stand."]],
		"gift": {"fans": 80}},
	{"id": "last_day", "act": "Act one", "title": "The last Saturday", "when": {"season": 1, "round": 13}, "scene": [
		["edith", "My husband proposed to me by that corner flag. We were losing four-nil. He said, 'It can't get worse.'"],
		["edith", "That's been my seat for forty-one years, counting the {years} with nothing to watch. I have never once left early."],
		["edith", "Whatever the table says tonight, you gave us a season. Now go and give us an ending."]]},
	{"id": "division4", "act": "Act two", "title": "Up", "when": {"division": 4}, "scene": [
		["edith", "We went up. I have said it out loud eleven times this morning. The postman has asked me to stop."],
		["priya", "Front page. Not the back, the front. We moved the mayor to page six."],
		["wim", "Bigger grounds from here. Bigger crowds. I've bought a second mower. She's called Marjorie."]],
		"gift": {"cash": 8000, "fans": 200}},
	{"id": "second_year", "act": "Act two", "title": "The petition", "when": {"season": 2, "round": 3}, "scene": [
		["priya", "The council had two piles on the table. Vane's plans, and Samuel Okoro's petition. Guess which one needed a trolley."],
		["vane", "Sentiment. I've built on sentiment before. It drains beautifully."],
		["edith", "He's putting it off until next year. That's what people do when they think they might lose."]],
		"gift": {"fans": 150}},
	{"id": "division3", "act": "Act two", "title": "People from elsewhere", "when": {"division": 3}, "scene": [
		["priya", "I met a couple at the station with our scarves on. They don't live here. They'd never been here. They came for the football."],
		["edith", "The cinema's opening again. Two nights a week. I've booked a seat. I shall leave that one early if I like."],
		["vane", "I've bought some shares in a football club. Kingsmere. Division one. I thought I'd see what all the fuss is about."]],
		"gift": {"cash": 15000, "fans": 400}},
	{"id": "division2", "act": "Act three", "title": "The offer", "when": {"division": 2}, "scene": [
		["vane", "Let me be plain. You're good at this. I didn't expect it, and I dislike being surprised."],
		["vane", "Kingsmere could use somebody like you, and I have a few votes there. New ground, no slope. Name the figure."]],
		"choice": [["I've already got a club.", {"fans": 700}, "Yes. I rather thought you'd say something like that."], ["Double it, and give it to the town.", {"cash": 40000}, "...You know, my nephew has the same expression when he's about to cost me money. Fine."]]},
	{"id": "division1", "act": "Act three", "title": "The top", "when": {"division": 1}, "scene": [
		["edith", "I looked us up in the newspaper this morning. I started at the bottom of the page, from habit. It took me a while to find us."],
		["wim", "They sent a man to inspect the grass. He took his shoes off. Said nothing for five minutes. Then he asked if I wanted a job."],
		["wim", "I said I've got one."],
		["edith", "One more season like the last ones, love. Just one more."]],
		"gift": {"cash": 60000, "fans": 1500}},
	{"id": "part1", "act": "The ground", "title": "The gate", "when": {"paid": 1}, "scene": [
		["edith", "The gate and the tea hut. Ours. I made the first cup myself. It was awful. I've never enjoyed one more."],
		["wim", "I could fix that gate now, you know. It's ours to fix."], ["edith", "Don't you dare."]], "gift": {"fans": 120}},
	{"id": "part2", "act": "The ground", "title": "The far stand", "when": {"paid": 2}, "scene": [
		["edith", "They've put a little brass plate on my seat. It says 'Edith'. As if anyone else would dare."],
		["vane", "Two parts of four. I confess I had not made a column for this in the spreadsheet."]], "gift": {"fans": 300}},
	{"id": "part3", "act": "The ground", "title": "The grass", "when": {"paid": 3}, "scene": [
		["wim", "Every blade. I went out last night and lay down on the centre spot. Seventy-one years old."],
		["wim", "Looked straight up. You can see the mill chimney from there. I never knew that."]], "gift": {"fans": 600}},
	{"id": "part4", "act": "The ground", "title": "The last brick", "when": {"paid": 4}, "scene": [
		["vane", "Well. There's the deed. I've signed it. My pen, as it happens, was a gift from a young engineer of yours."],
		["vane", "I came to a match in the end, you know. Paid at the gate and everything. I stayed until the whistle."],
		["edith", "Did you, now. And?"],
		["vane", "...The onions are very good."],
		["edith", "That key nobody knew? I tried it last night. It opens the trophy cabinet."]], "gift": {"fans": 1500}},
	{"id": "champion", "act": "The end", "title": "Hometown", "when": {"champion": true}, "scene": [
		["priya", "I wrote the whole report before the match. In case we lost. It was very good. I've never been so happy to throw something away."],
		["wim", "They're all out there on my grass. Thousands of them. Dancing on it. Ruining it."],
		["wim", "Leave them be."],
		["edith", "All those years in that seat, and tonight I couldn't see a thing. Everyone was standing."],
		["edith", "Champions. The whole country. From here."],
		["edith", "Go on out. They're singing for you. And love? Mind the gate."]], "gift": {"cash": 100000, "fans": 4000}},
]

static func _holds(when: Dictionary, club: Club) -> bool:
	for key: String in when:
		var v: Variant = when[key]
		match key:
			"season":
				if club.league.season != v: return false
			"round":
				if club.league.round_no < v or club.league.finished(): return false
			"division":
				if club.best_division > v: return false
			"paid":
				if club.parts_paid < v: return false
			"champion":
				if not club.champions: return false
			_: assert(false, "unknown condition " + key)
	return true

## The next beat to play, or nothing.
static func next(club: Club) -> Dictionary:
	for b in BEATS:
		if not b.id in club.seen and _holds(b.when, club):
			return b
	return {}

## The same beat with its {words} filled in, ready to be shown.
static func told(b: Dictionary, club: Club) -> Dictionary:
	var out := b.duplicate()
	out.scene = b.scene.map(func(l: Array) -> Array: return [l[0], club.story.fill_in(l[1], club)])
	return out

static func find(id: String) -> Dictionary:
	for b in BEATS:
		if b.id == id:
			return b
	return {}

static func rent(parts_paid: int) -> int:
	return RENT * (PARTS.size() - parts_paid) / PARTS.size()

## What the player should be aiming for, in one line.
static func aim(club: Club) -> String:
	if club.champions and club.parts_paid == PARTS.size():
		return "The ground is yours and the title is won. Everything from here is for the joy of it."
	if club.champions:
		return "Champions! Now buy back the rest of the ground."
	if club.league.division > 1:
		return "Finish in the top two and climb to division %d." % (club.league.division - 1)
	return "Win division one. The whole country, from here."
