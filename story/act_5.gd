class_name Act5
## Division 1. The Last Nineteen.
const TITLE := "The Last Nineteen"
const SCENES := [
{"id": "holt", "name": "The Blue Box", "set": "gate", "cast": ["holt"], "round": 2, "text": """
A long dark car has been parked across from the gate since eight. At nine the man in the back gets out, says something to the driver, and crosses the road by himself.
He tries the gate. It doesn't move. He doesn't swear at it. He puts his shoulder under the bar, and lifts.
holt: It always did that.
holt: Casimir Holt. I'm the chairman of Kingsmere. The last time I came through here I was the captain, and I had better knees.
He takes a flat blue box out of his coat and opens it on the gatepost. There's a medal in it. CHAMPIONS. The velvet hasn't got a mark on it.
holt: The League telephoned on the Tuesday. Nobody at this end was answering. Would we care to wait, or would we take the title? Our chairman asked his captain.
holt: I was twenty-six. I had a bad ankle, and I'd been chasing your lot round this pitch for seventy-one minutes. I said we'd take it.
? So you got the medal.
	holt: I got a medal.
? Why have you come now?
	holt: I read about your groundsman. I've had myself driven here three times since. This is the first time I've got out.
holt: {Years} years. When my children ask me what it's for, I say it's for football.
holt: I've spoken to my board. I can sign it over to you. The title. There's a form. It would be yours by lunchtime.
? We don't want it given. We want it played.
	@ flag answer played
	holt: Yes.
	holt: Yes, I rather hoped you'd say that.
? And if we play for it, and lose?
	@ flag answer asked
	holt: Then I'll wear it. And I'll know what it's for.
	You shut the box, and hand it back to him.
	you: Then we'd better play.
if treasurer
	On his way past the officers' board he stops. TREASURER, C. OSEI. He takes his hat off to it, and puts it back on.
@ trust town 1
holt: You'll be getting my strongest side. I want that understood. I'm not sending you anybody's thirds.
He gets the gate right on the way out, too.
"""},

{"id": "net", "name": "The Side Netting", "set": "board", "cast": ["captain"], "round": 4, "text": """
if !captain_plays
	{captain} doesn't play any more, but still comes, every match, an hour early, and stands behind this goal.
if promised
	captain: I said, ask me when we get to the top. You haven't asked. You've just been standing near me a lot.
else
	captain: There's a thing I've never told you, boss. I nearly did once, on a coach.
{captain} is holding a kit bag. It isn't this season's. It isn't any season's you recognise.
captain: I was {captain_then}. I was behind this goal. This one here.
if flight
	captain: I saw him hit it. It was coming right at me, and it was still going up. And then there wasn't anything.
else
	captain: They were coming right at me, all of them, and somebody swung a leg at it. And then there wasn't anything.
captain: And nobody moved. And I thought, my job's the ball. That's my whole job. So I went to get it.
captain: I walked out from the boards with my hands in front of me, and I counted, and there was the post. And I felt along the net. And there it was. On the ground, in the back of the net.
The bag is open. The ball inside it is brown and cracked, and somebody has kept it pumped up for {years} years.
@ fact ball
? It went in?
	captain: That's what I thought! I was going to tell everybody. I was going to be famous.
? You found the ball.
	captain: I found the ball. I sat on it all night. I was so happy.
captain: And I came back in the morning, in the light. And there was a hole in the side netting you could have led a cow through.
captain: So it went in. Or it went past the post, and through the hole, and rolled up in the same place. And I'm the only person alive who knows there's a question.
captain: I've scored that goal ten thousand times, boss. I've missed it about ten thousand, too. I'd just like somebody to kick it again. I'd like to find out.
? Bring it. On the night.
	captain: This one?
	you: It's the match ball. It's the only one it can be.
? Does Wim know?
	captain: He's never said. He asked me once if I wanted a lend of a pump.
	captain: He didn't ask what for.
	captain: I'll bring it. On the night. I've got my own pump now.
{captain} does the bag up, and gets as far as the corner flag, and comes back to check it's done up.
"""},

{"id": "marble", "name": "Their Firsts", "set": "touch", "cast": ["captain", "kid"], "moment": "kickoff", "if": "kingsmere_next", "text": """
It's the same coach. This time it's the first team that gets out of it.
if sold_kid
	The last one off is wearing a brown wool coat that very nearly fits.
	kid: Hello, boss.
	? You've grown.
		kid: There's a person whose job is food as well.
	? You're going to be awful to us, aren't you?
		kid: I'm going to try, yeah.
		kid: Is that all right?
		you: I'd be offended if you didn't.
	kid: Is it still late, the second bus?
else
	kid: Nine pitches. And they still had to come here.
	{kid} looks up at the stand, and then all the way round it.
	kid: I used to do this bit on the second bus, boss.
	kid: I'd got the weather wrong.
captain: This one's ninety minutes and three points. That's all it is. The other one's for later.
captain: Come on. That's the shirt.
"""},

{"id": "lamps", "name": "Forty-eight Lamps", "set": "touch", "cast": ["comfort", "gus", "wim"], "round": 8, "text": """
The electrician reads out the list as if it were a will. Forty-eight lamps. All new cable. \"Nothing wrong with the old switch. And you've got birds in two of them.\"
comfort: Twenty-six thousand euros. I've done it three ways and it's twenty-six thousand euros.
gus: Put me down for a lamp.
gus: What? The pub does all right. Put me down for one. In my dad's name.
By Sunday there's a page from a ledger taped up in the launderette window. Forty-eight lines, one for each lamp. Some people sign for a whole one. Some streets share.
The baker. The school, in coins. \"Dennis, Fairhaven.\" \"E. Pell, in a private capacity.\" \"A friend in Kingsmere. C.H.\"
The last line is filled in with blue ink, in very small, very upright letters. \"E. Osei. Paid in full.\"
wim: I'll get the jackdaws down. They won't go for a stranger.
And that leaves one thing. On the night, somebody has to put the lights on.
? Wim. It should be Wim.
	@ flag switch wim
	@ trust wim 1
	wim: I kept the switch. I've not touched it. Not since. I've painted round it.
	wim: What if it sticks?
	comfort: Then you push, and you lift.
? Comfort. For her father.
	@ flag switch comfort
	@ trust comfort 1
	comfort: I'd need to read the meter first.
	Then she remembers something she's left in machine six, and it's a while before she's back.
? Both of them. Together.
	@ flag switch both
	@ trust comfort 1
	@ trust wim 1
	They don't look at each other.
	comfort: He'll have to wash his hands.
	wim: I'll wash my hands.
"""},

{"id": "tray", "name": "Where They All Jump", "set": "touch", "cast": ["tove"], "round": 10, "text": """
if corner=free
	There's a brass plate on the rail by the scoreboard. THE ELEVEN. NO CHARGE. She's polishing it with her cuff.
else
	There's a brass plate on the rail by the scoreboard. THE ELEVEN. PAID UP. She's polishing it with her cuff.
tove: I went up to Saint Agnes. I said, Mum, we're going to finish it. The match. We need the end of the song. How does it end?
tove: And she did the drum for me. On her tray. All of it, perfect. And she got to the place, and she stopped, and she looked at me, ever so pleased, and she said, \"That's where they all jump.\"
tove: And that's it. That's all there is. It's gone.
She isn't crying. She's a big woman looking very hard at a very small corner flag.
tove: So we had a meeting. The Eleven. And we think it should be you. You opened the gate.
@ sound drum
Four beats of the drum. \"And when they tell us it's time to go...\" What do they sing?
? \"Go home? We ARE home!\"
	@ flag line home
? \"Not yet! Not yet! Not yet!\"
	@ flag line yet
? \"Ask us again when it's over!\"
	@ flag line over
tove: ...
tove: Say it again.
\"{line}\"
tove: Oh, that's good. Oh, they're going to break something with that.
You both turn round and look at the stand.
if stadium>=2
	tove: It's all right. Wim's been up there. He jumped on every single row. He did it on Tuesday, when he thought nobody was looking.
else
	tove: Wim says we can jump one row at a time. He's made a list.
"""},

{"id": "plates", "name": "Behind the Number One", "set": "board", "cast": ["comfort", "juno"], "round": 12, "text": """
The board has to be cleaned before the night. It's only a matter of taking four plates off four nails. Nobody wants to be the one.
comfort: Oh, for heaven's sake.
She goes up the ladder in her good shoes. The seven comes off. The one comes off. Behind the one there's an envelope, folded into the frame, gone brown at the edges.
It says EBENEZER, in square carpenter's pencil.
juno: That was there the whole time? I've been LOOKING at it the whole time?
comfort: I haven't got my glasses.
Her glasses are on her head. She's holding the letter out, and after a moment you understand who she's holding it out to.
You read it to her.
\"Ebenezer. I have written this nineteen times. This is the one I have the least excuse for, so it's the one I'm leaving.\"
\"The stand was going. It was my stand, and I had let them on to it. Wim put the lights out, and he was right to. You paid the bill. I know you paid it, because I was behind you in the queue.\"
\"I have let them say it was you, because I am a coward and you are not, and I thought you could bear it better. That was a wicked thing to think about a friend.\"
\"I'm putting this where somebody will find it on the day they finish the match. I hope you're there. I hope you make them all stand up. Anselm.\"
@ fact letter
At the far end of the ground, the mower stops.
comfort: \"I was behind you in the queue.\"
comfort: All those Sundays. And the one man who saw him do it was four streets away, mending chairs.
? I'm sorry, Comfort. For him.
	comfort: You weren't there. It isn't yours to be sorry for.
	comfort: But I'll take it. Thank you. I'll take it on my father's behalf.
? He hoped somebody would read it out.
	comfort: He hoped somebody would do it for him. Again.
	comfort: I'll read it out. To all of them. And I'll do the voices.
	@ flag letter aloud
@ trust comfort 1
She folds it along its old folds, and opens the ledger, and puts it in at page sixty.
comfort: There. That's where he'd got to.
"""},

{"id": "eve", "name": "One Night in May", "set": "centre", "cast": ["pell", "comfort", "wim", "captain", "juno", "tove"], "round": 14, "moment": "summer", "text": """
The season is over. The last table has been printed. There's one match left to play in it, and it started {years} years ago.
Nobody said to meet here. It's just that they've all come.
if letter=aloud
	Comfort has read them the letter. She did the voices. There's only one voice in it, but she did it very well.
juno: Four thousand listeners. FOUR THOUSAND. The lighthouse has asked for the team news.
pell: I have brought the regulation. In case anybody should ask to see it.
pell: I have also brought sandwiches.
He's smaller than his letters. He looks up at the scoreboard, and it's a while before he looks anywhere else.
pell: The match will resume at seventy-one minutes. The score is {score}. A free kick to the home side, from the place where the ball was last played.
captain: I'll put it down myself. I know where it goes.
wim: Grass is cut.
comfort: Of course it is. It's Friday.
? Get some sleep, all of you.
	Nobody moves. You hadn't really thought they would.
? Say nothing.
	For once in this town, nobody else does either.
A goose walks across the centre circle, between all those feet, looking neither left nor right.
if goose_job=staff
	pell: Is that the member of staff?
if goose_job=horse
	pell: Is that the horse?
if goose_job=fined
	pell: I kept the stub of your receipt, you know. I had it framed.
The light goes, a bit at a time, the way it does in May. Soon you can't see who's got the sandwiches. Nobody goes home.
wim: Right, then.
"""},

{"id": "whistle", "name": "The Final Whistle", "set": "centre_night", "cast": ["holt", "captain", "kid", "tove", "wim", "comfort", "pell"], "round": 14, "moment": "whistle", "crowd": true, "text": """
It's a small, ordinary whistle, and it goes three times. It has been a very long time coming.
if result=won
	You've won it. {score_end}. For a second nobody makes a sound, as if they'd all like to check with somebody first.
	Then Tallow Lane makes a noise they complain about in Saltmarsh.
	captain: It's over. Boss, it's OVER. We finished it!
	Casimir Holt comes across the grass with the blue box in his hand. He's holding it out before he gets there.
	holt: I've been looking after this for you.
if result=drew
	{score_end}. Everybody looks at everybody else.
	holt: On the night, a draw would have done for us.
	holt: I don't want it, though. Not by myself. I've tried that.
	pell: The regulations make no provision for sharing a title.
	pell: ...I could make some provision. I've brought a pen.
	captain: It's over, boss. It finished. We actually finished it.
if result=lost
	You've lost it. {score_end}. There's a silence, and you find that you're waiting for it to hurt.
	Casimir Holt takes the medal out of its box, and for the first time in his life he puts it round his neck.
	if answer=asked
		holt: I said I'd wear it.
	holt: Thank you. I mean that. I know what it's for.
	Then somebody starts clapping. It's Comfort. Then it's a stand, and then it's all of them, on and on, for eleven players lying flat on their backs on Wim's grass.
	captain: We lost. We actually LOST! It's got an END!
if sold_kid
	kid: It's full, boss. I'm in the wrong shirt, but it's full.
else
	kid: It's full, boss. It's actually full.
In the front row there's a wheelchair, and a blanket, and a very old woman with both hands flat on her knees, still keeping time.
tove: Mum? That was it. They sang it, the last line, all of them. Was that it, Mum? Was that how it went?
Inga Lind thinks about it.
\"No,\" she says.
\"Mine rhymed.\"
She pats the blanket flat. \"Do it again.\"
Nobody goes home. The players don't. Kingsmere don't. There's a man in a bow tie asking everybody, one after another, if this is the football, and it turns out he's a lighthouse keeper.
It's nearly midnight when Wim comes and finds you, with his cap in his hands.
wim: Shall I turn them off, then?
He isn't asking you. He's asking her.
comfort: Leave them on, Wim.
comfort: It's paid for.
"""},

{"id": "monday", "name": "The Edges", "set": "gate", "cast": ["wim", "comfort", "juno"], "round": 14, "moment": "whistle", "text": """
Monday.
There's an entry in the book at the League, typed, with a ruler laid under it. \"Tallow Lane versus Kingsmere. {score_end}. Ninety minutes. Finished.\" The column adds up.
juno: I got a letter! From the government! They've given me a LICENCE!
juno: I'm legal. It's horrible. I don't know what to do with my hands.
On Sunday, for the first time anybody can remember, the light wasn't on at the Osei table. She'd gone for a walk. She went all the way to the sea. She says it was adequate.
if wednesdays
	comfort: It's Monday. I only have him on Wednesdays.
	wim: It's a very clean jacket now.
	comfort: It's getting there.
She has a parcel for you, wrapped in brown paper, in a perfect square.
It's a sock.
comfort: It was in the lining of the coat. {kid}'s. Do you know, I nearly left it there.
And then everybody's got something to be getting on with, and it's you and Wim, and the gate, and the grass.
? What happens now?
	wim: There's a match in August. There generally is.
? Is it four hours? If you do the edges?
	wim: Two, with somebody helping.
You push. You lift.
@ sound honk
Behind the wall, something white and furious has seen somebody who might, possibly, be offside.
"""},
]
