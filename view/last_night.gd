class_name LastNight
extends Node
## The two halves of one match. `opening` is the old club's title match, up to the moment the lights go out.
## `ending` is the last nineteen minutes, played by your team, all those years later.
signal over(night: Dictionary)

const START := 64.0
const STOP := 71.0
const PEOPLE := {"shirt": "f2b705", "name": "Tallow Lane"}
## Dennis, at the top of the stand. The tape of this is what Juno finds in Act III, so his last lines are quoted there.
const DENNIS := [
	[0.0, "Hospital Radio, Dennis here, top of the stand. Twenty-six minutes left of the season. Hold on to something. I am."],
	[65.6, "If you've only just come round: it's one-all, and one more goal makes us champions of everything."],
	[67.2, "Three thousand in here if there's a soul. They're all bouncing. I can feel it in the floorboards."],
	[68.8, "Hello, that's a new one. They've got a new song. They've made us a new one for the last night."],
]
const VERSES := [[69.4, 0], [70.0, 1], [70.6, 2], [71.0, 3]]

var view: MatchView
var closing := false
var said := {}
var dark := -1.0 ## seconds since the lights went out
var struck := -1.0 ## seconds since the shot that beat the lights
var matches := 0
var flight := false
var shot_from := Vector2.ZERO
var goals_seen := 0
var last_line := ""
var switch_words := ""
var years := "" ## how long the match has been waiting, in words
var lift := -1.0 ## seconds until the lights come on, in the ending
var jumped := false

## The old club against Kingsmere, sixty-four minutes gone.
static func opening_match() -> MatchSim:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var sheets: Array[TeamSheet] = []
	for side in 2:
		var s := TeamSheet.new()
		s.name = "Tallow Lane" if side == 0 else "Kingsmere"
		s.kit = Kit.make(Color(PEOPLE.shirt), Color("20242c"), Kit.Pattern.PLAIN) if side == 0 else League.kit_of(League.rival(1))
		for i in 11:
			var p := PlayerCard.new()
			p.id = -100 * (side + 1) - i
			p.name = Names.person(rng)
			p.number = i + 1
			p.role = TeamSheet.FORMATION[i][0]
			p.look = rng.randi() % 20
			p.hair = rng.randi() % 5
			Club.fill_attrs(p, rng, 70.0 if side == 0 else 66.0)
			s.cards.append(p)
		if side == 1:
			s.cards[2].name = "Casimir Holt"
		sheets.append(s)
	## Slower than a normal match, so that the seven minutes last about a minute.
	var m := MatchSim.new(sheets[0], sheets[1], 71, 400.0, Facilities.ROLL[1], 0.004)
	m.resume(START, [1, 1], Vector2(12.0, 4.0), 0)
	return m

## Your team against Kingsmere, from where it stopped.
static func ending_match(club: Club) -> MatchSim:
	var n := club.story.night
	var m := MatchSim.new(club.sheet(), club.rival_sheet(), hash("%s/last nineteen" % club.name), 630.0,
		Facilities.ROLL[club.levels.pitch - 1], Facilities.BUMPS[club.levels.pitch - 1])
	m.resume(STOP, [n.home, n.away], Vector2(n.x, n.y), 0)
	return m

func _init(for_view: MatchView, is_ending := false) -> void:
	view = for_view
	assert(view.skip_intro, "these matches start in the middle, without a walk-out")
	closing = is_ending

func _ready() -> void:
	goals_seen = view.sim.goals.size()
	if not closing:
		view.hud.station = "HOSPITAL RADIO"
		view.hud.say("One more goal and the title is yours", 5.0, UiKit.GOLD)
	else:
		## The ground is dark and full. Somebody has a hand on the switch.
		view.stadium.switch(false)
		view.sfx.silence()
		## Everybody takes their place before the clock stops, or the lights would come on over an empty pitch.
		view._process(0.0)
		view._broadcast(1.0)
		view.paused = true
		view.marker.visible = false
		view.hud.hint_t = 0.0
		view.hud.bare = true
		view.hud.caption = "It's dark at Tallow Lane.\nThe ground is full, and nobody has said a word."
		lift = 9.5

func _say_once(key: String, text: String) -> void:
	if not said.has(key):
		said[key] = true
		view.hud.speak(text)

func _physics_process(dt: float) -> void:
	if closing:
		_end(dt)
	else:
		_open(dt)

# --- The night the lights went out ----------------------------------------

func _open(dt: float) -> void:
	if dark >= 0.0:
		_in_the_dark(dt)
		return
	var m := view.sim
	if view.paused or view.angle >= 0:
		return
	for d: Array in DENNIS:
		if m.clock >= d[0] and not said.has(d[1]):
			## "It's one-all" only while it is.
			if d[0] == 65.6 and m.score[0] != m.score[1]:
				said[d[1]] = true
				continue
			_say_once(d[1], d[1])
	for v: Array in VERSES:
		if m.clock >= v[0] and not said.has(v[1]):
			said[v[1]] = true
			view.hud.sing(Song.LINES[v[1]], 5.5)
			view.sfx.hit("drum", 0.7)
			view.buzz = 0.8
	if m.goals.size() > goals_seen:
		goals_seen = m.goals.size()
		view.hud.speak("It's IN! Ward six, it's IN! Ring your bells!" if m.goals.back().team == 0 else "Oh, no. Oh, nurse.")
	## The seventy-first minute goes slowly, the way everybody remembers it.
	if m.clock > STOP and m.phase == MatchSim.Phase.PLAY:
		m.clock = minf(m.clock - dt * MatchSim.HALF_MINUTES / m.half_seconds * 0.72, STOP + 0.98)
	if struck < 0.0 and m.clock > STOP + 0.12 and m.phase == MatchSim.Phase.PLAY:
		if m.shot_by != null and m.shot_by.team == 0 and m.shot_age < 0.06 and m.owner == null:
			struck = 0.0
			flight = true
			shot_from = m.shot_by.pos
			view.hud.speak("And he's hit it, oh, he's HIT that...")
			view.sfx.hit("crack")
		elif m.clock > STOP + 0.72:
			_say_once("again", "And here they come again, will you listen to this, will you LISTEN to them...")
			if m.clock > STOP + 0.96:
				struck = 0.0
				shot_from = m.ball.flat()
				view.sfx.hit("crack")
	if struck >= 0.0:
		struck += dt
		var near := absf(m.ball.pos.x) > Pitch.HALF_L - 4.0 and flight
		if struck > (0.55 if flight else 0.9) or near or m.phase != MatchSim.Phase.PLAY:
			_out()

func _out() -> void:
	dark = 0.0
	view.paused = true
	view.stadium.switch(false)
	view.sfx.silence()
	view.sfx.hit("clunk")
	view.hud.bare = true
	view.hud.verse_t = 0.0
	view.hud.air_t = 0.0
	view.hud.toast_t = 0.0
	view.marker.visible = false

func _in_the_dark(dt: float) -> void:
	var was := dark
	dark += dt
	if was < 1.6 and dark >= 1.6:
		view.hud.speak("Oh.")
	if dark > 4.0 and matches < 60 and fmod(dark, 0.09) < dt:
		matches += 1
		view.stadium.strike_match(matches)
	if dark > 3.4: ## look up at the stand, where the matches are
		var k := 1.0 - exp(-dt * 1.4)
		var to := view.cam.transform.looking_at(Vector3(0, 2.0, -42.0))
		view.cam.transform = view.cam.transform.interpolate_with(to, k)
		view.cam.fov = lerpf(view.cam.fov, 26.0, k)
	if was < 5.2 and dark >= 5.2:
		view.hud.caption = "Seventy-one minutes. %d-%d.\nNobody ever saw where the ball came down." % view.sim.score if flight \
			else "Seventy-one minutes. %d-%d.\nNineteen minutes from the end of the season." % view.sim.score
	if was < 10.5 and dark >= 10.5:
		view.hud.caption = "They never put the lights back on."
	if dark > 14.0:
		over.emit(state())

func state() -> Dictionary:
	return {"home": view.sim.score[0], "away": view.sim.score[1], "x": shot_from.x, "y": shot_from.y, "flight": flight}

func _unhandled_input(event: InputEvent) -> void:
	## Let people who have seen it move on.
	var pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A
	if pad or event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_S:
		if dark > 5.6 and dark < 10.0:
			dark = 10.45
		elif dark > 11.0:
			dark = 14.0
		elif closing and lift > 1.2 and lift < 8.0:
			lift = 5.6 if lift > 5.6 else 1.2

# --- The last nineteen ----------------------------------------------------

func _end(dt: float) -> void:
	var m := view.sim
	if lift > 0.0:
		var was := lift
		lift -= dt
		if was >= 5.6 and lift < 5.6:
			view.hud.caption = switch_words
		if was >= 1.0 and lift < 1.0:
			view.sfx.hit("clunk")
			view.stadium.switch(true)
			view.sfx.silence(false)
			view.hud.caption = ""
			view.buzz = 1.0
		if lift <= 0.0:
			view.paused = false
			view.hud.bare = false
			view.hud.speak("This is Roof Radio. This is the last nineteen minutes of a match that started before I was born.")
		return
	if view.paused or view.angle >= 0:
		return
	var lead := m.score[0] - m.score[1]
	if m.clock > 74.0:
		_say_once("ball", "That's the same ball. That's the ACTUAL ball. It's been in a kit bag since before I existed.")
	if m.clock > 77.0:
		_say_once("dennis", "Dennis is here! Dennis from the hospital! He's holding the other microphone! He's saying... he's not saying anything. He's just nodding.")
	if m.clock > 80.5:
		_say_once("wim", "Wim isn't watching the match. Wim's watching the stand.")
	for i in 4:
		if m.clock > 83.0 + i * 0.75 and not said.has(i):
			said[i] = true
			view.hud.sing(Song.LINES[i], 6.0)
			view.sfx.hit("drum", 0.8)
			view.buzz = 0.7 + i * 0.1
	if m.clock > 86.3 and not jumped:
		jumped = true
		view.hud.sing(last_line, 7.0)
		view.sfx.hit("drum")
		view.buzz = 1.8
	if m.clock > 87.2:
		_say_once("stand", "They jumped! They all JUMPED! Wim's got his hand on it! It's not moving! IT ISN'T MOVING! NOT A HAIR!")
	if m.clock > 89.2:
		_say_once("late", "One minute! One minute left of %s YEARS!" % years if lead == 0 else ("We're winning it! Oh, somebody hold my hand! Dennis! DENNIS!" if lead > 0
			else "We're behind. And you know what? Nobody's leaving. Nobody's going ANYWHERE."))
	if m.goals.size() > goals_seen:
		goals_seen = m.goals.size()
		view.hud.speak("IT'S IN! IT'S IN! I'M NOT EVEN ON THE ROOF! I'M ON THE PITCH! IT'S IN!" if m.goals.back().team == 0 else "They've scored. It's all right. It's all right! It's FOOTBALL! That's what it's supposed to do!")
