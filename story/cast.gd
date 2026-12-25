class_name Cast
## Everybody who speaks. `captain` and `kid` are players from your own squad, so their names change from club to club.
const PEOPLE := {
	"wim": {"name": "Wim Tarrant", "job": "Groundsman",
		"about": "Past seventy. Has cut this grass every Friday since before you were born, including the years nobody played on it. Talks about grass when he means people."},
	"comfort": {"name": "Comfort Osei", "job": "Treasurer, launderette owner",
		"about": "Washes the kit and keeps the books. Never throws away a receipt. Her father was treasurer on the night the lights went out."},
	"juno": {"name": "Juno Baek", "job": "Roof Radio",
		"about": "Was seventeen when you opened the gate. Broadcasts from the launderette roof with a coat-hanger aerial. Has never met a closed door she didn't take as an invitation."},
	"tove": {"name": "Tove Lind", "job": "The Eleven, drum",
		"about": "Leads eleven supporters who sing like eleven hundred. Her mother wrote their song. It has no last line."},
	"captain": {"name": "", "job": "Your captain",
		"about": "Grew up two streets away. Shakes every hand in the room and says very little about the first time he stood on this pitch."},
	"kid": {"name": "", "job": "First out of the academy",
		"about": "Takes two buses to training and runs from the second stop."},
	"gus": {"name": "Gus Marlow", "job": "Landlord of The Wick",
		"about": "Runs the pub on the corner of Tallow Lane. Knows exactly what happened that night, because he has been telling it for years."},
	"pell": {"name": "Mr Pell", "job": "League registrar",
		"about": "Writes letters. Each one quotes a regulation. He was a junior clerk on the night the lights went out."},
	"holt": {"name": "Casimir Holt", "job": "Chairman of Kingsmere",
		"about": "Captained Kingsmere on the night. Has owned a champion's medal ever since and has never worn it."},
	"you": {"name": "You", "job": "", "about": ""},
}

## Where each trust level leaves you with somebody, from cold to close.
const WARMTH := ["wary of you", "polite", "getting used to you", "on your side", "would go through a wall for you"]

static func warmth(points: int) -> String:
	return WARMTH[clampi(points + 1, 0, WARMTH.size() - 1)]
