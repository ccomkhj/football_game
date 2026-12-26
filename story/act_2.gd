class_name Act2
## Division 4. Paid in Full.
const TITLE := "Paid in Full"
const SCENES := [
{"id": "two_buses", "name": "Two Buses", "set": "touch", "cast": ["kid"], "round": 1, "text": """
The academy has a register now. {kid_full} is the first name in it. Comfort has left room for another two hundred.
It's seven in the morning. Training is at ten. There's somebody kicking a ball against the wall, left foot, over and over, saying sorry to the wall when it goes wrong.
kid: Am I late?
kid: It's two buses. I get off the second one early and run the rest. You save forty cents.
? What do you want out of all this?
	kid: I want to play here when it's full.
	kid: I know it isn't going to be full. I just think about it on the second bus.
? Have you had any breakfast?
	kid: I've had a breakfast.
	kid: ...I've had a biscuit.
	@ cash -150
	You add a line to the budget called Breakfast. Comfort asks to meet it.
	By Thursday she's bringing eggs.
kid: Can I ask you something? When I say \"what's that scoreboard about\", why does everybody go and do something else?
Over by the far goal, {captain} has started picking up training cones. There were only four. It's taking a while.
"""},

{"id": "shutter", "name": "Still Owing", "set": "street", "cast": ["comfort"], "round": 2, "text": """
The launderette shutter is down at nine in the morning. It hasn't been down at nine in the morning for thirty years.
Somebody has painted two words across it, a metre high. STILL OWING.
comfort: They've spelled it right. That's something.
comfort: I did wonder how long we'd have. Nobody minded me while there wasn't a club. You would go and get promoted.
? Fetch two brushes and a bucket.
	@ flag shutter scrubbed
	@ trust comfort 2
	It takes two hours. Neither of you says much. At some point you notice there's a third brush going, and it's {kid}, and nobody mentions it.
? Paint over it in the club's colours.
	@ flag shutter painted
	@ trust comfort 1
	@ fans 30
	comfort: Is that the paint from the gate?
	you: There was half a tin left.
	comfort: I know there was. I've got it down as half a tin.
	By noon it's the brightest building in the street, and she's standing across the road, looking at it with her head on one side.
? Go round to the Wick and ask who did it.
	@ flag shutter wick
	@ trust comfort -1
	Nobody at the Wick did it. Nobody at the Wick knows who did. Everybody at the Wick is looking into their glass.
	When you get back she's scrubbed it off by herself, and her hands are red.
	comfort: Did you win?
comfort: Your kit's ready. Thirty-five socks. I haven't given up on the other one.
"""},

{"id": "sundays", "name": "Nineteen Years of Sundays", "set": "wash", "cast": ["comfort"], "round": 4, "text": """
Comfort puts a ledger down on top of machine six. Green cloth, red corners. It lands more heavily than a book should.
comfort: The club's accounts, for that year. He wasn't meant to keep them. I'd like you to look at page one.
Page one has been added up in blue ink. Then again in black. Then in pencil. Then in green, which must have been all there was in the house.
comfort: Every Sunday, after church. He'd clear the table, get this out, and check it. Nineteen years.
comfort: People think he was trying to prove he was right. He wasn't. He was looking for the mistake.
comfort: He wanted to find it. If he'd made it, you see, then he could say sorry, and it would be over.
@ fact ledger
comfort: He did find one. He'd paid the window cleaner twice. The man had died by then, so he went round and apologised to the son.
? But it wasn't the one he was looking for.
	comfort: No. It was four euros.
? When did he stop?
	comfort: The March he died. He was on page sixty.
She lines the ledger up with the edge of the machine.
comfort: I do the Sundays now. I haven't found it either.
comfort: He paid that bill. I know he did. But there's no receipt in here, and my father without a receipt is like that goose without an opinion. It doesn't happen.
Machine six gets to the end of its cycle, shudders, and is quiet.
comfort: So either I didn't know him, or I haven't looked everywhere. I've been putting off finding out which.
"""},

{"id": "pocket", "name": "Check the Pockets", "set": "wash", "cast": ["comfort"], "round": 6, "text": """
comfort: Sit down.
You look for the whites.
comfort: Sit anywhere.
You've never heard Comfort Osei say \"sit anywhere\".
comfort: First rule of a launderette. Check the pockets. I've found wedding rings. I found a ferret, once. Thirty years, I've checked every pocket that's come through that door.
comfort: Except one. He died in March, and I hung his match coat up in the back, and I thought, I'll do it on Monday.
There's a coat on the counter. Brown wool. It's been cleaned, at last, and pressed.
comfort: {kid} was cold. That's all it was. {kid} was waiting for the bus, and I thought, there's a good coat in there doing nothing. So I checked the pockets.
She puts a small square of paper in front of you, and takes her hand away slowly, as if it might blow off.
TALLOW LANE A.F.C. ELECTRICITY, QUARTER TO MAY. PAID IN FULL, CASH. The stamp is from the day before the match.
@ fact receipt
comfort: Nineteen years he looked for that. It was on the hook behind him.
? He was right.
	comfort: He was right. And nobody told him.
	@ trust comfort 1
? I'm so sorry, Comfort.
	comfort: Don't be sorry. Be a witness. Read me the date again.
	You read it to her again. In the end you read it four times.
	@ trust comfort 1
It's a very small piece of paper. What happens to it now?
? Put it up at the gate, where everybody has to walk past it.
	@ flag receipt gate
	@ fans 40
	comfort: Behind glass. And not with a pin. I'm not having a hole in it.
	On Saturday nobody says a word about it. But there's a queue at the gate, and it isn't for tickets.
? It's hers. She decides who sees it.
	@ flag receipt hers
	@ trust comfort 1
	comfort: Then I'll show them one at a time, in person, with the coat on. I've made a list. It's alphabetical.
	comfort: Marlow's under M. He can wait for it.
if treasurer=quiet
	There's one more thing to do. You wait until it's dark, and take a brush down to the gate, and paint a line on the officers' board that should have been there a year ago.
	In the morning somebody has gone over your lettering, and straightened the E.
	@ trust comfort 1
That evening {kid} goes for the bus in a brown wool coat that comes down to the boots. Comfort stands in the doorway until it comes.
"""},

{"id": "who_then", "name": "So They Got Turned Off", "set": "wick", "cast": ["gus"], "round": 8, "text": """
if receipt=gate
	gus: I've seen it. I had to queue.
else
	gus: I've seen it. She came in with the coat on. In the middle of the quiz.
gus: All right. So he paid.
gus: I'm not saying anything. I'm only saying. If the bill was paid, then the lights didn't get cut off.
gus: So they got turned off.
? By who?
	gus: Don't look at me. I was fourteen and I was carrying a tray.
? That's what I'd like to know.
	gus: I'd go careful. This town's had one answer for {years} years. It's got comfortable on it.
gus: There was a switch room under the old stand. Always locked. I know because I tried the door, when I was a lad. We all did.
gus: So who had a key?
He opens his mouth to answer himself. You watch him get there, and not like it, and shut it again.
@ trust town 1
gus: I've got to see to the barrel.
On your way out he gives you two bags of crisps, and won't take any money for them.
"""},

{"id": "bugle", "name": "Regulation 31", "set": "registry", "cast": ["pell"], "round": 10, "text": """
pell: Dear President. Regulation 31 limits musical instruments at League fixtures to \"one bugle\".
pell: I am told that yours is a drum, and that it can be heard in Saltmarsh.
? Reply: then Saltmarsh should sing back.
	@ flag bugle saltmarsh
	pell: Dear President. I passed on your letter. Saltmarsh have asked what key it is in.
? Reply: it's a very wide bugle.
	@ flag bugle wide
	pell: Dear President. I have amended the register. One bugle, wide.
pell: P.S. I am required to send each club a copy of its own record. Yours has one line in it from before your time.
pell: \"Tallow Lane versus Kingsmere. {score}. Seventy-one minutes. Abandoned.\"
pell: I mention it only because the column will not add up. Everything else in the book is won, drawn or lost.
pell: In {years} years nobody has ever asked me about it. That is not a complaint. It is just a very quiet office.
"""},

{"id": "fifty_three", "name": "Fifty-three Steps", "set": "touch", "cast": ["kid"], "round": 11, "text": """
It's past nine at night. The ground is locked, and there's somebody on the pitch.
{kid} is walking from the halfway line towards the goal with both eyes shut, counting.
kid: Fifty-one. Fifty-two. Fifty-three.
{kid} puts out a hand, and there's the post.
kid: I wanted to know what it was like for them. When it went dark.
kid: It's all right, actually. If you go slowly. If you know where everything is.
kid: {captain} showed me how. You don't rush, and you count out loud, so nobody walks into you.
? Where did {captain} learn that?
	kid: Here, I think.
	kid: I asked which night, and I got told to do ten laps.
? You've missed the second bus.
	kid: I know. I was going to run.
	The launderette van is outside the gate with its engine going. Comfort is behind the wheel, pretending to read a map of a town she's lived in all her life.
"""},

{"id": "paid", "name": "Row C", "set": "stand", "cast": ["comfort"], "round": 14, "moment": "summer", "if": "up", "text": """
Promoted again. Half the town came to Tallow Lane to hear it on the radio. An hour after the whistle there's one person left in the stand. Row C. She's brought a cushion.
comfort: I've never sat down in here. Did you know that? I always stand at the back, by the way out. In case.
comfort: People kept nodding at me. It's exhausting.
comfort: A woman I've never met gave me a boiled sweet and said, \"He was always very civil, your father.\" {Years} years she's been carrying that about.
? What did you say to her?
	comfort: I said thank you. Then I went behind the tea hut for a while to look at the wiring.
? He'd have liked today.
	comfort: He'd have liked the goal difference.
	comfort: ...He'd have liked today.
She gets up, and brushes off the cushion, and folds it into a square.
comfort: I'm not finished, you know. That's one name crossed off. I've never left a list like that.
Down on the pitch, Wim has stopped the mower. He stands there with his hand on it.
Then he starts it up again, and turns it round, and does a piece he's already done.
"""},
]
