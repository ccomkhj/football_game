class_name Act3
## Division 3. Fourteen Seconds.
const TITLE := "Fourteen Seconds"
const SCENES := [
{"id": "tape", "name": "Dennis", "set": "roof", "cast": ["juno"], "round": 1, "text": """
juno: Shut the hatch. Sit. You need to hear this with both ears.
juno: So the hospital used to have its own radio, for the patients. A man called Dennis did the football, live, from the top of the stand, to nine people with broken legs.
juno: Nine listeners! I know! I had to go for a walk.
She holds up a cassette. Brown plastic, a strip of pencil. T. LANE V KINGSM. LAST GAME.
? How did you find it?
	juno: They're clearing the basement. I asked for everything nobody wanted. That's my whole method.
	juno: I've been through four hundred tapes. It was mostly harp.
? Play it.
	juno: I've played it sixty times. I'm going to play it sixty-one.
Hiss. Then a roar with no edges to it, three thousand people singing, and a man shouting happily over the top of them.
if flight
	\"...and he's hit it, oh, he's HIT that...\"
else
	\"...and here they come again, will you listen to this, will you LISTEN to them...\"
juno: Hear the song? They're on the fourth line. Now.
@ sound crack
Crack.
It's short and dry and enormous, like a branch going in a hard frost.
@ sound clunk
Then, a second later, much smaller: clunk.
And the roar stops. It doesn't fade. It stops, like three thousand people all breathing in.
\"Oh,\" says Dennis.
Then there are fourteen seconds of nothing at all, and the tape runs out.
@ fact tape
juno: Crack. Clunk. Dark. In that order. A power cut doesn't go clunk. That's a hand on a switch.
juno: Somebody turned those lights off. On purpose. With nineteen minutes to go and three thousand people in the ground.
@ trust juno 1
? What's the crack?
	juno: I don't know! I've got a list, and it's at the top, and it's underlined!
? Who else has heard this?
	juno: Dennis. Me. You.
	juno: I rang him. He's in Fairhaven now. He said he'd rather not think about the crack. He said he'd felt it in his feet.
"""},

{"id": "two_keys", "name": "Two Keys", "set": "wash", "cast": ["comfort", "juno"], "round": 3, "text": """
Comfort has cleared the folding table and laid out one sheet of paper, ruled into columns. At the top she's written KEYS.
comfort: Page eleven of the ledger. \"Switch room, new lock. Two keys cut.\" My father paid for them, so there's a receipt, so we know. Two. Not three.
juno: One for the groundsman.
comfort: One for the president.
Nobody says anything for a moment. Behind you, a machine goes into its spin.
comfort: I'm sorry. I'd have told you on your own. She was already here.
juno: I'm always already here.
The groundsman was Wim Tarrant. The president was Anselm Rook, who left you a key in a biscuit tin, and who in all the years you knew him never once mentioned that he'd owned a football club.
@ fact keys
? He wouldn't have. Not my grandfather.
	comfort: No. That's what I said about mine. My father, I mean.
	comfort: Nobody believed me either.
? Then it was one of the two of them.
	comfort: Yes.
	juno: Unless somebody borrowed...
	comfort: Juno.
	juno: Yeah. OK.
You all find you're looking out of the window. Across the road, through the open gate, Wim is on his knees on the pitch, doing something careful to a very small piece of grass.
? I'll go and ask him.
	juno: He'll say something about drainage.
	comfort: Let him finish what he's doing first.
	It's dark by the time he finishes. By then you've thought of eleven ways to start, and you don't use any of them.
? Not yet.
	comfort: No.
comfort: I'd like it to have been a stranger. I've thought about it a good deal. I'd really like it to have been a stranger.
"""},

{"id": "offer", "name": "The Good Cup", "set": "touch", "cast": ["kid"], "if": "kid_here round>=5", "late": "kid_here !seen:marble", "text": """
{kid} is at the wall at seven in the morning, which is normal, and isn't kicking anything, which isn't.
kid: A man from Kingsmere came round. He had a folder. My mum gave him the good cup.
kid: They've got nine pitches. They've got a person whose whole job is sleep.
kid: They'll give the club forty-five thousand. And they'd teach me properly, and if I was good enough I'd be in their first team in a couple of years.
kid: I said I'd ask you first.
? Go. And write to Comfort, or she'll worry.
	@ flag sold_kid yes
	@ cash 45000
	kid: Are you sure?
	you: No. Go anyway.
	kid: I'd be playing against you.
	you: I'd hope so.
	{kid} gets as far as the road, then runs back to the launderette, and tries to give Comfort the brown coat.
	\"Keep it on,\" you hear her say. \"It's colder there.\"
	@ sell_kid
? Stay. We're not finished here, and nor are you.
	@ flag kid_stayed yes
	@ fans 120
	@ trust town 1
	kid: OK.
	kid: I'd already told my mum I wasn't going, to be honest. She said to ask you anyway. She said it was polite.
	kid: She kept the folder. It's a really good folder.
	The ball starts up against the wall again before you've reached the gate. Left foot. Sorry. Left foot.
"""},

{"id": "seconds", "name": "Their Seconds", "set": "touch", "cast": ["captain"], "moment": "kickoff", "if": "captain_plays kingsmere_next", "text": """
Kingsmere's second team has its own kit man. The kit man has his own kit.
captain: Everybody's gone quiet, boss. You, Comfort. Wim's gone quiet, and he was starting from low.
? What was it like at your end, {captain}? When it went dark?
	captain: I was {captain_then}.
	{captain} looks down the pitch towards the scoreboard, and then at the floor.
	captain: I do want to tell you something about that. I just want to say it right. I've only got one go at it.
	captain: Ask me when we get to the top.
	@ flag promised yes
? Never mind that. Let's just play.
	captain: Best idea anybody's had all week.
captain: Come on. That's the shirt.
"""},

{"id": "air", "name": "Nine O'Clock", "set": "roof", "cast": ["juno"], "round": 8, "text": """
juno: I want to put it out. The tape. Tonight, nine o'clock, the crack, the clunk, all fourteen seconds.
juno: I've got two hundred listeners now. It'd be all over town by breakfast.
? Do it. People have a right to hear it.
	@ flag tape aired
	@ trust juno 1
	@ trust wim -1
	@ fans 80
	She plays it at nine. At one minute past, all the way along Tallow Lane, there's a light on in every kitchen and nobody moving in any of them.
	At the far end there's one dark window. It's Wim's.
? Not until we know what it means.
	@ flag tape held
	@ trust wim 1
	juno: That's what everybody's said for {years} years. Not yet. Best leave it.
	juno: Fine. But I'm writing down that I wanted to. With the date.
	For someone who only knows two volumes, she goes down the ladder very quietly.
? Play it to the people who were there. One at a time.
	@ flag tape quiet
	@ trust juno 1
	juno: That'll take weeks.
	you: You've got a ladder and a tape player.
	So she does. Kitchens, sheds, the back of the barber's.
	juno: You know what's strange? They all do the same thing. When it gets to the crack.
	juno: They look at their feet.
"""},

{"id": "long_grass", "name": "A Finger Long", "set": "touch", "cast": ["tove", "comfort"], "round": 10, "then": "same_place", "text": """
It's Friday, and the grass is long.
It isn't very long. It's a finger, perhaps. But it's Friday, and nobody in this town has ever seen it like that.
tove: I had a go. I've done a strip.
The strip starts well. In the middle, it goes round something.
tove: The Linesman was asleep.
comfort: I knocked. He said through the door that it was his knee.
? His knee was all right on Tuesday.
	comfort: I said that. Through the door.
? I'll go.
	comfort: Take him these. Don't say who they're from. He'll know. Nobody else irons a handkerchief.
"""},

{"id": "same_place", "name": "The Same Place", "set": "shed", "cast": ["wim"], "round": 10, "text": """
if tarp
	You find him in the shed behind the stand, sitting in the dark, next to something long under a green tarpaulin.
else
	You find him under the old stand, sitting in the dark, with his back against the steel prop.
wim: Who's cutting it?
you: Tove.
wim: Dear God.
? What's the matter, Wim?
	wim: I'm tired. I've been tired since a Friday. I thought it'd wear off.
? Nobody's angry with you.
	wim: No. That's the trouble with it.
wim: I'll tell you a thing about grass. You can have a bad patch, and turf over it, and it'll look grand. It'll look grand for years.
wim: But it comes up. And it always comes up in the same place.
He turns his cap round in his hands, all the way round, like somebody trying to find the end of a roll of tape.
wim: Let me finish the season. I'd like to have it nice for the last day.
wim: Then ask me.
? I will.
	@ trust wim 1
? You don't have to tell me anything.
	@ trust wim 1
	wim: I do, though. That's what I've been sat here finding out.
On Saturday the lines are so straight they look as if they've been drawn with a ruler. Next to the corner flag there's a very small strip, going round something, that he's left just as it was.
"""},

{"id": "ask_me", "name": "Not a Hair", "set": "touch", "cast": ["wim"], "round": 14, "moment": "summer", "if": "up", "text": """
Promoted. There's bunting. Somebody has tied a ribbon on the goose, and is now at the hospital.
Wim isn't at the party. He's walking the touchline with the Linesman stepping along behind him. When he sees you he doesn't stop, but he slows down.
wim: You didn't ask.
? I thought you'd tell me when you were ready.
	wim: Your grandfather did that. Waited. He was a terrible man for waiting.
? I'm asking now.
	wim: Aye. Not today, though. There's bunting.
wim: They all came here to listen to it, this afternoon. And when Juno said we were up, they jumped. The whole lot of them, up and down, like daft things.
if stadium>=2
	wim: I wasn't listening. I was watching the stand. And it didn't move. Not a hair.
	wim: I stood there and I looked at it and I thought, well. There you are, then. That's what it's supposed to do.
else
	wim: I was underneath, with my hand on that prop. The whole ninety minutes. My arm's gone dead.
	wim: You'll have to build a new one. Before you win anything else. I mean it.
wim: First Friday of the new season. Come to the shed. Bring Comf...
wim: No. Come on your own. If I can say it once, I can say it twice.
"""},
]
