class_name Screenplay
extends RefCounted
## Reads one scene written as plain text and plays it a step at a time. The screen and the tests use the same reader.
##
##   Any plain line is narration.
##   wim: A line spoken by somebody in Cast.
##   ? A thing you can say or do. Options that follow each other make one choice.
##   	Lines indented with a tab under an option happen only if it was picked.
##   if goose=yes
##   	Lines indented under `if` happen only when it holds. `else` works too.
##   @ fans 40
##   	Effects: cash, fans, trust <who> <n>, flag <name> <value>, fact <id>, sell_kid, sound <name>.

var story: Story
var club: Club
var queue: Array = []
var asked: Array = [] ## the options on screen, waiting for choose()
var again := false ## reading an old scene again changes nothing

func _init(for_club: Club, text: String) -> void:
	club = for_club
	story = club.story
	queue = parse(text)

## Turn the text into nested steps: [{type, ...}].
static func parse(text: String) -> Array:
	var rows: Array = []
	for raw in text.split("\n"):
		if raw.strip_edges() != "":
			var depth := raw.length() - raw.lstrip("\t").length()
			rows.append([depth, raw.strip_edges()])
	return _block(rows, 0)

static func _block(rows: Array, depth: int) -> Array:
	var out: Array = []
	while not rows.is_empty() and rows[0][0] >= depth:
		assert(rows[0][0] == depth, "too deeply indented: " + rows[0][1])
		var line: String = rows.pop_front()[1]
		if line.begins_with("? "):
			var option := {"say": line.substr(2), "steps": _block(rows, depth + 1)}
			if not out.is_empty() and out.back().type == "ask":
				out.back().options.append(option)
			else:
				out.append({"type": "ask", "options": [option]})
		elif line.begins_with("if "):
			out.append({"type": "if", "test": line.substr(3), "steps": _block(rows, depth + 1), "other": []})
		elif line == "else":
			assert(not out.is_empty() and out.back().type == "if", "else without if")
			out.back().other = _block(rows, depth + 1)
		elif line.begins_with("@ "):
			out.append({"type": "do", "words": Array(line.substr(2).split(" "))})
		else:
			var cut := line.find(": ")
			var who := line.left(cut) if cut > 0 else ""
			if Cast.PEOPLE.has(who):
				out.append({"type": "line", "who": who, "text": line.substr(cut + 2)})
			else:
				out.append({"type": "line", "who": "", "text": line})
	return out

## The next thing to show: a line, a choice, an effect that has just happened, or the end.
func next() -> Dictionary:
	assert(asked.is_empty(), "a choice is waiting")
	while not queue.is_empty():
		var step: Dictionary = queue.pop_front()
		match step.type:
			"line":
				return {"type": "line", "who": step.who, "text": story.fill_in(step.text, club)}
			"ask":
				asked = step.options
				return {"type": "ask", "options": asked.map(func(o: Dictionary) -> String: return story.fill_in(o.say, club))}
			"if":
				queue = (step.steps if story.holds(step.test, club) else step.other) + queue
			"do":
				if step.words[0] == "sound":
					return {"type": "sound", "name": step.words[1]}
				if again:
					continue
				var note := story.apply(step.words, club)
				if note != "":
					return {"type": "note", "text": note}
	return {"type": "end"}

func choose(i: int) -> void:
	assert(i >= 0 and i < asked.size())
	queue = asked[i].steps + queue
	asked = []
