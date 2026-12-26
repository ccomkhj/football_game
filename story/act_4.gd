class_name Act4
## Division 2. Good for Eight Hundred.
const TITLE := "Good for Eight Hundred"
const SCENES := [
{"id": "beam", "name": "Good for Eight Hundred", "set": "shed", "cast": ["wim"], "round": 1, "text": """
The first Friday. It smells of cut grass and creosote. Wim has swept.
if tarp
	He unties the knot. It takes him some time. Then he pulls the tarpaulin off all at once, the way you'd take off a plaster.
else
	You go in under the old stand, bent double, to where the steel prop is. He lifts the torch to the beam above it.
The beam is cracked. It hasn't split along the grain the way old wood does. It's cracked across, two thirds of the way through, and the edges are as sharp as teeth.
On the side, in square carpenter's pencil: GOOD FOR 800. A. ROOK.
wim: He built it himself. It was a good stand. It was good for eight hundred, and he wrote it on there so nobody'd forget.
wim: I counted them on. That was my job. Eight hundred, click, shut the gate. And there was two thousand more still out in the lane, and it was the last night, and your grandfather couldn't bear it.
wim: He opened the other gate. He couldn't say no to anybody. We'd four windows in this whole ground, and two window cleaners.
? How many were on it?
	wim: Fifteen hundred. Thereabouts. I'd stopped clicking.
? Did he know?
	wim: He knew what he'd written. I think he'd got to believing it was a manner of speaking.
wim: I was underneath. Seventy minutes gone. I could hear it working. And over my head they were singing that song.
wim: You know what they do on the last line of that song.
? They jump.
	wim: They jump.
? Nobody's ever heard the last line.
	wim: No. I saw to that.
wim: Fourth line, it went. Crack. Right above me. I'd got about four seconds until fifteen hundred people came down on it all at once.
wim: And if I shout, they run. One staircase. You shout \"it's going\" at fifteen hundred people with one staircase, and you've killed them yourself.
wim: But the switch was there. It was just there, by my hand. And I thought, what do people do when the lights go out?
wim: They stand still.
He lets that be for a moment.
wim: They stood ever so still. And then they did what people do. They lit matches. They got hold of whoever was next to them. They came down those stairs one at a time, saying \"mind the third one, love\", to folk they'd never met.
wim: Twenty minutes. I stood there with my back against it, as if that'd help. When the last one was off, it dropped a hand's width and stopped.
wim: Three thousand people. One lad lost a shoe.
@ fact beam
@ fact switch
? You saved all of them.
	wim: Aye. I did do that.
? Why didn't you tell anybody?
	wim: I was going to. I was going to go round in the morning.
wim: Your grandfather came to my door that night. He was grey. He said, \"They'll have me up for it, Wim.\" And they would have. And I said, well, give it a day or two.
wim: And by Monday they were all saying Osei hadn't paid the bill.
wim: And it went quiet. You see? It had an answer, and it went quiet. And he was a proud man, Ebenezer. He never shouted about it. And a week's not long. And then a year's not so much longer than a week.
wim: {Years} years. It's not a penance, the grass. People have said that. I just didn't know where else to be.
"""},

{"id": "who_tells", "name": "Six Days", "set": "touch", "cast": ["wim"], "round": 2, "text": """
wim: I'll do whatever you say. I know that's not brave. I've noticed that about myself.
There's one person who has to hear it before anybody else does.
? You tell her, Wim. Today. I'll walk you to the door.
	@ flag told wim
	@ trust wim 1
	@ trust comfort 1
	He takes his cap off at the corner of the street, and carries it the rest of the way.
	You wait outside. Through the glass you can see eight machines going round and two people not moving at all.
	When he comes out he walks straight past you. A good way up the road he stops, and puts his cap back on, and it takes him two tries.
? I'll tell her. She should hear it from my family.
	@ flag told you
	@ trust comfort 1
	You tell her standing up, because sitting down would feel like asking for something. You don't leave anything out.
	You watch her hands. They go on folding the same towel, smaller and smaller, until it can't be folded any more.
	\"Thank you,\" says Comfort Osei. \"I'd like you to go home now.\"
? Give me a few days to think.
	@ flag told late
	@ trust comfort -1
	wim: Aye. That's what we said.
	You get six. Comfort can add up. She has a tape, two keys, and a groundsman who can't look at her. On Thursday night she's at your door with the ledger under her arm.
	\"How long have you known?\"
	\"Since Friday.\"
	\"That's six days,\" she says. \"I'm not going to say anything about six days. I only want you to know that I counted them.\"
"""},

{"id": "wednesday", "name": "Come Back on Wednesday", "set": "wash", "cast": ["comfort", "wim"], "round": 3, "text": """
The launderette is open. Of course it is.
if told=wim
	comfort: He told me himself. He stood about where you are. I'll give him that.
if told=you
	comfort: You did it standing up. I noticed that.
if told=late
	comfort: Six days. I said I wouldn't mention it, and I'm not.
comfort: He was a brave man. I want that written down first. I've been up all night, and I've done it as a ledger. Two columns.
comfort: On this side, fifteen hundred people. Some of them with children on their shoulders. Half the people who cross the road when they see me are only here to cross it because of him.
comfort: On this side, one man. Every Sunday, for nineteen years.
comfort: And it won't come out. I'm very good at this, and I've done it five times, and it will not come out.
? Perhaps it doesn't have to.
	comfort: It does to me.
? What do you want to happen to Wim?
	comfort: Nothing. I want him to cut the grass. It's very good grass. I just don't know that I can look at it.
The bell over the door goes.
It's Wim, with his cap in one hand. Over his other arm there's an old work jacket with a burn on the cuff, the size of a match.
wim: I've brought some washing.
It's so quiet you can hear the dryers cooling.
comfort: We're closed.
The sign on the door says OPEN. All three of you look at it.
comfort: Come back on Wednesday.
wim: What happens on Wednesday?
comfort: I shall still be angry. But I'll have a machine free.
@ flag wednesdays yes
"""},

{"id": "microphone", "name": "Pretend It's the Goose", "set": "centre", "cast": ["wim", "juno", "tove", "gus", "comfort"], "round": 5, "crowd": true, "text": """
Nobody's allowed to go home after the match. That was Juno's idea. She's run a cable from the launderette roof all the way to the centre circle.
juno: It's on. It's live. Just talk. Pretend it's the goose.
Wim Tarrant, who has said perhaps two hundred words to this town in {years} years, takes his cap off in front of all of it.
wim: I turned the lights off.
wim: It was me. It wasn't Ebenezer Osei. He'd paid it. He'd paid it the day before. He paid everything the day before.
He tells them. The gate, the beam, the fourth line, the four seconds. He tells it badly, in the wrong order, mostly to the grass. Nobody coughs.
wim: I should have said so in the morning. I let a good man carry it, because he was better at carrying things than me. And he never put it down.
wim: That's all. The grass is cut.
Nobody claps. The radio in the tea hut is a second behind, so they all hear it twice. \"The grass is cut.\"
if tape=aired
	They've all heard the crack. They heard it at nine o'clock at night, in their kitchens. Now they know what it was.
if tape=quiet
	All over the ground, people are looking at their feet.
if tape=held
	juno: You said wait till we knew what it meant. OK. This is what it meant.
Then, in row C, an old woman gets to her feet. \"I was on that stand,\" she says. \"I had my boy on my shoulders.\"
\"Me and my dad,\" says a man by the rail, and stands up.
tove: My mum. Front row. She was just about to sing.
They go on getting up, here and there, and then everywhere, and it takes you a moment to see what they're doing. They're being counted.
@ trust town 2
@ fans 200
Gus Marlow is the last. He's at the back, by the tea hut. He has told this story across a bar for years, and he has always left a bit out.
gus: I was on the stairs. I had a tray.
And now they've all turned round, the whole ground, and they're looking at Comfort Osei.
She looks back at them. She looks at her watch.
comfort: Well. Some of us have shirts to wash.
But she takes the long way out. She goes all the way round by the touchline, slowly, with her father's ledger under her arm. Row after row, people say good afternoon. She answers every one of them. It takes her twenty minutes.
"""},

{"id": "tablecloths", "name": "Forty Degrees", "set": "wash", "cast": ["comfort", "gus"], "round": 7, "text": """
There's a van outside the launderette. It's been there for twenty minutes, with somebody sitting in it.
gus: I've brought some tablecloths.
comfort: I can see that.
gus: It's all of them, really.
He goes back to the van. He makes four trips. When he's finished you can't see machine six.
comfort: These have been to Eastvale.
gus: They have. They do a terrible job. They always did a terrible job. {Years} years, everything's come back smelling of soup.
gus: It was me who did your shutter.
comfort: I know it was. I've seen your specials board. Nobody else does a G like that.
if shutter=painted
	comfort: I like it better the new colour.
else
	comfort: It came off. It took a good deal of soap. I've put it down under Sundries.
? Stay very still.
	You stay very still. So does he.
? Take a sudden interest in the dryer.
	It's a good dryer. It has three settings.
gus: I don't know what to say.
comfort: No.
She's counting. She holds one up to the light, and sighs, and puts it on a different pile.
comfort: Thirty at sixty degrees. The rest at forty. Thursday. That'll be a hundred and eighty-four euros.
gus: Right.
gus: ...Right!
comfort: In advance. And I'll give you a receipt.
@ trust town 1
And then Gus Marlow does cry, all over the tablecloths. She lets him. They're going in the wash anyway.
"""},

{"id": "pencil", "name": "The Pencil", "set": "shed", "cast": ["wim"], "round": 9, "text": """
wim: You haven't asked about him.
? I'm not sure I want to know.
	wim: No. You'd best, though.
? What did he do, afterwards?
	wim: I'll tell you what he did.
wim: He came down on the Monday to lock up. He went in under there, and he put his hand flat on that beam, on his own writing. I went and made a tea and drank it and came back, and he hadn't moved.
wim: Then he said, \"Keep it short, Wim. In case.\" He never said in case of what. And he never came through that gate again. Not on a Friday, any road.
wim: But there's not a chair in the school he didn't mend. Every pew in the church. Wouldn't take a penny. Folk thought he was a saint. If you thanked him, he went scarlet.
? He could have told the truth.
	wim: Any day he liked. He walked round with it every day, the same as me.
? He left me the key.
	wim: He did.
	wim: He could have thrown it in the canal. He ate a tin of biscuits, so he'd have something to post it in.
There's a sign-writer outside with a pot of white paint. The stand needs a name, and he's paid by the hour.
? The Osei Stand.
	@ flag stand osei
	@ trust comfort 2
	Comfort reads it from the other side of the road, for some time. \"He'd want to know what the paint cost,\" she says.
? The Eight Hundred.
	@ flag stand eight
	@ trust wim 1
	wim: So nobody forgets.
	you: So nobody forgets.
? The Rook and Osei Stand.
	@ flag stand both
	@ trust comfort 1
	Comfort reads it from the other side of the road, for some time. \"Alphabetical,\" she says. \"It ought to be alphabetical.\"
	By Thursday it's been repainted. The Osei and Rook Stand.
"""},

{"id": "nineteen", "name": "Regulation 19", "set": "registry", "cast": ["pell"], "round": 11, "text": """
pell: Dear President. I am writing to you about Regulation 19.
pell: I should explain that I read the regulations through every winter. There is not much else to do here in the winter.
pell: Regulation 19 concerns abandoned matches. Such a match may be resumed \"at the next convenient date, from the minute and the score at which it stopped, provided that both clubs are members of the same division.\"
pell: It does not say how long one may wait. I have looked. I have looked on the back.
pell: The Board has asked me to correct this. I have written out the correction, and I now find I have no stamps. I expect I shall find some when it no longer matters.
pell: Kingsmere play in Division One.
pell: You will understand that I am not able to advise you. I only enclose the current table.
@ fact unwhistled
? Read it again, slowly.
	There's a note in the margin, in pencil. \"No final whistle. I checked.\"
? Run to the launderette.
	You've read it out before you're through the door. Comfort takes the letter from you, and reads it, and goes to get her other glasses, and reads it again.
	\"There's something in the margin,\" she says. \"In pencil. It says, 'No final whistle. I checked.'\"
pell: P.S. I was the junior clerk on the night. It was I who typed the entry in the book. The President of the League wanted it to say \"void\". A void match never happened.
pell: I typed \"abandoned\".
pell: I have never been sure why. It is the only brave thing I have ever done, and nobody noticed, which at the time was a relief.
"""},

{"id": "one_more", "name": "You'd Need the Lights", "set": "touch", "cast": ["tove", "wim", "juno", "comfort"], "round": 14, "moment": "summer", "if": "up", "text": """
Division One. There is no Division Nought. You've run out of up. You did it away from home, and they all came here to listen, and nobody's left.
tove: We did a cake in the shape of a one! It's mostly just a stick!
juno: Say it on air. Go on. Everybody's listening. What happens next year?
? We finish the match.
	@ fans 150
	You'd think they'd cheer. They don't. It goes round the ground like wind going over long grass, as everybody turns to tell whoever's behind them.
? We play Kingsmere. For ninety minutes. And then for nineteen.
	@ fans 150
	There's a pause while the whole ground does the sum. Then the noise starts at the scoreboard end, and comes round to you like something being unrolled.
When it's quiet again, somebody clears his throat.
wim: You'd need lights.
Everybody looks up. Everybody had stopped seeing them, years ago, the way you stop seeing a hill.
wim: I'm only saying. If it's the same match. You'd need the lights on.
comfort: That's not in the budget.
She gets out her pencil.
comfort: ...How many lamps?
"""},
]
