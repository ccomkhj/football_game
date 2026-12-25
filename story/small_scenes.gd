class_name SmallScenes
## Short scenes that answer what you do: what you build, how you win and lose, and how long you stay in one division.
## Each plays once, at most one every few matches. `now` scenes do not wait their turn.
const SCENES := [
{"id": "old_stand", "name": "Not That One", "set": "shed", "cast": ["wim"], "now": true, "if": "stadium>=2 !seen:beam", "text": """
It takes four men a morning to take down the old stand. Your grandfather put it up in one summer, with a borrowed saw and a flask.
When the last lorry's loaded, Wim is standing in front of it.
wim: Not that one.
He means a beam. It's as long as a bus and black with age, and there's a steel prop strapped to it that isn't on any drawing.
? It's only firewood, Wim.
	wim: Then I'll be warm.
? What's the prop for?
	wim: Holding it up.
	You wait. Wim turns out to be better at waiting than you are.
He throws a green tarpaulin over it and ties it down, with the sort of knot you use for things you don't want opened.
wim: I'll tell you about that one when I've found the words. They're in here somewhere.
Then he takes the steel counter out of his coat, looks at the new stand, and shuts the counter in a drawer.
wim: Shan't be needing that. This one's good for anybody.
@ flag tarp yes
"""},
{"id": "old_stand_late", "name": "Down It Comes", "set": "shed", "cast": ["wim"], "now": true, "if": "stadium>=2 seen:beam !seen:old_stand", "text": """
They take down the old stand on a Monday. Wim asks to do the last bolt himself.
wim: That's all of it, then.
He's kept the one beam. He's sanded round the pencil, and left the pencil.
wim: The new one's good for anybody. I read the drawings. I read them twice. I rang the man up.
"""},
{"id": "relegated", "name": "The Wrong Way", "set": "touch", "cast": ["wim", "tove"], "now": true, "if": "relegated seen:eleven", "text": """
Nobody makes a cake for going down.
tove: We did talk about it. We couldn't agree on the shape.
wim: I've seen this ground go quiet, and this isn't it. That was quiet. This is just a bad year.
? We'll be back.
	tove: Course we will. We know the way now.
? I'm sorry.
	wim: What for? It's still here. Look at it.
The Eleven sing the whole song, up to where it stops, in the rain. All eleven of them came. You counted.
"""},
{"id": "right_once", "name": "The Linesman Is Right", "set": "touch", "cast": ["wim", "juno"], "if": "round>=4", "text": """
juno: Stop everything. Stop. I've been back through my notes.
juno: Second half, fifty-eighth minute. The Linesman honked. I wrote down the time, because I always do.
juno: He was offside. He was ACTUALLY offside. By a foot.
Wim puts down his rake. All three of you look at the goose. It's asleep, with its head under its wing, like anybody after a hard day.
? Should we tell it?
	wim: Best not. It'll only want paying.
? Once in all this time.
	wim: Makes you wonder about the other times.
"""},
{"id": "dip", "name": "The Dip", "set": "touch", "cast": ["wim"], "if": "pitch>=2", "text": """
The pitch has been levelled. Wim walks the whole of it, very slowly, in his socks.
wim: There was a dip, just here. By the penalty spot. Forty years I knew that dip.
wim: Many a good striker's gone home and thought about that dip.
? Do you miss it?
	wim: No. ...A bit.
? It's better now, though?
	wim: Oh, it's better. The ball goes where you kick it. Some of them aren't going to like that.
"""},
{"id": "socks_luck", "name": "Lucky Socks", "set": "wash", "cast": ["comfort", "captain"], "if": "captain_plays winning>=4", "text": """
There's a pair of socks on the counter, standing up by themselves.
captain: I wore them for the first win. I can't wash them now, can I? We'd lose.
comfort: Four matches.
captain: They're lucky.
comfort: They're a solid.
? Wash them.
	They're washed at sixty. {captain} watches them go round the way you'd watch somebody off at a station.
	comfort: If you lose, you may blame me. People do. I'm used to it, and I'll have been right about the socks.
? Keep them, then. Just this once.
	comfort: Then they live outside.
	There's a hook on the launderette wall now, at the far end. Nobody's ever stolen what's on it.
"""},
{"id": "yellow", "name": "Yellow Isn't Dead", "set": "touch", "cast": ["wim"], "if": "losing>=3", "text": """
Three defeats in a row. You find that you've walked to the ground without exactly deciding to.
wim: Look at that. By the corner. It's gone yellow.
wim: Folk see yellow and they think it's finished. They want to dig it all up. It's not dead, it's just not showing you anything.
? What do you do with it?
	wim: Not much. You keep off it, and you keep turning up.
? Is this about the football?
	wim: It's about that corner.
	wim: ...It's a bit about the football.
"""},
{"id": "four_clear", "name": "On Purpose", "set": "wash", "cast": ["comfort"], "if": "won lead>=4", "text": """
comfort: Well. I heard. Everybody heard. I was in the bath and I heard.
She holds up a shirt. It's brown. It used to be another colour.
comfort: This isn't playing football. This is somebody sitting down in the mud after a goal and moving about. On purpose.
? They were happy.
	comfort: I can see that they were happy. I can see it all up the back.
? I'll speak to them.
	comfort: You will not. I'll need the good powder, that's all. {gf} goals. Honestly.
She's humming. You decide not to mention it.
"""},
{"id": "flat", "name": "Seven Buckets", "set": "touch", "cast": ["captain"], "if": "captain_plays lost behind>=3", "text": """
captain: I've told them to forget it. Then I've told them to remember it. I think I've confused the back four.
captain: You know when you're bailing out a boat, and you think, seven more buckets and that's it? And it isn't?
? And then what?
	captain: Then it's just buckets, boss. You stop counting. You're a person with a bucket.
? You've never been in a boat.
	captain: No. I've got an uncle.
captain: We'll be all right. I looked round at the end and nobody had their hands on their hips.
"""},
{"id": "phone_in", "name": "Line One", "set": "roof", "cast": ["juno"], "if": "seen:roof round>=6", "text": """
juno: And tonight, for the first time, a phone-in! I've got a phone! It's my nan's! Line one, you're on Roof Radio!
There's a long crackle, with waves in it.
\"Good evening,\" says a voice. \"Is this the weather?\"
juno: ...It's the football.
\"Ah,\" says the voice. It seems to think about that. \"Is it going well?\"
? Tell him yes.
	\"Good,\" says the voice. \"I'll stay on, then. It's been mostly fog.\"
? Tell him it's changeable.
	\"It generally is,\" says the voice. \"I'll write it in the log.\"
juno: That's the lighthouse! He KNOWS! He knows we're not the weather, and he's staying!
"""},
{"id": "hostage", "name": "The Drum Is Missing", "set": "touch", "cast": ["tove"], "if": "round>=9 seen:eleven", "text": """
tove: They've got the drum.
tove: Saltmarsh. We stopped for chips. We came out, and there was the van, and there was a note. \"HA HA.\"
? What do they want for it?
	tove: Nothing! They just wanted it! It's a really good drum!
? How do you steal a drum that size?
	tove: You need eleven people. That's what hurts. They've got eleven as well.
It comes back on Thursday, on a coal lorry, polished. There's another note. \"WE CAN'T GET IT TO DO WHAT YOURS DOES. SORRY.\"
"""},
{"id": "same_songs", "name": "Same Again", "set": "touch", "cast": ["tove", "comfort"], "if": "stay>=2 round>=3", "text": """
tove: Same division, same songs, same hill on the coach where everybody has to get out and push. I love it. I've made friends at the services.
comfort: There's a saving, too. We've still got last year's programmes. I've changed the year with a pen.
? We should be higher than this.
	tove: Yeah, probably. We'll sing you up there. It's only slower than being good.
? It isn't a bad place to be.
	comfort: No. My father used to say you should be able to add up a season without a ruler. Some years it just takes longer.
"""},
{"id": "third_time", "name": "What the Roller Said", "set": "touch", "cast": ["wim"], "if": "stay>=3 round>=5", "text": """
There's a hole in the penalty area. Wim's standing in it. He looks extremely pleased.
wim: I've found the roller.
wim: Three seasons we've been here. I thought, I'll see how far down it's got. Four foot. It's been going down an inch a month and never said a word.
? Leave it. It's part of the foundations.
	wim: That's what I thought. If we get stuck here for good, we'll have the flattest rock in the league.
? Get it out.
	It takes a tractor and most of the Eleven. It comes up like a tooth. The first thing it does is roll into the goal.
	wim: One nil.
"""},
{"id": "labels", "name": "Names in Collars", "set": "wash", "cast": ["comfort"], "if": "academy>=2", "text": """
There are thirty small shirts on the line, in order of size, like something seen through the wrong end of a telescope.
comfort: The youth team. I've sewn their names in. Every one of them has already swapped with somebody.
? So the names are wrong?
	comfort: The names are right. The children are wrong.
? How many of them can play?
	comfort: I've no idea. But they've all got a clean collar, and somebody knows what they're called. I'd call that a start.
"""},
{"id": "running_nowhere", "name": "The Machine", "set": "touch", "cast": ["captain"], "if": "captain_plays training>=3", "text": """
captain: Have you been in the new gym, boss? There's a machine where you run and you don't go anywhere.
captain: And there's a woman with a clipboard who asked me what I ate on Tuesday. And then she wrote it down. And then she looked at it.
? What did you eat on Tuesday?
	captain: That's between me and the clipboard.
? Is it helping?
	captain: I did the stairs to my flat this morning without holding on to the rail. First time since I was twenty.
	captain: I went back down and did it again.
"""},
{"id": "compliment", "name": "A Compliment", "set": "touch", "cast": ["wim"], "if": "pitch>=5", "text": """
It's the best pitch in the country. A man came with an instrument and said so. Wim is standing at the edge of it and won't step on.
wim: I don't rightly know what to do with my Fridays.
? It still needs cutting.
	wim: It does. It takes twenty minutes. I've started talking to it, to fill the time.
? Your grass, Wim. You did that.
	wim: No. That's not grass, that. That's a compliment.
The Linesman has no such worries. It walks out to the centre spot, looks round at perfection, and does what geese do.
wim: There we are. That's better.
"""},
{"id": "wednesday_two", "name": "The Second Wednesday", "set": "wash", "cast": ["comfort", "wim"], "if": "wednesdays round>=5", "text": """
It's Wednesday. The bell goes at ten exactly. He's been standing outside since quarter to.
wim: Morning.
comfort: Machine four.
He puts in one jacket. It's the same jacket as last week. It was clean last week. Nobody brings this up.
For thirty-five minutes, the two of them watch it go round.
comfort: He liked marmalade.
wim: ...Did he?
comfort: On cheese.
wim: Good Lord.
The machine clicks, and stops.
comfort: Next week, then.
"""},
{"id": "wednesday_ten", "name": "A Later Wednesday", "set": "wash", "cast": ["comfort", "wim"], "if": "seen:wednesday_two round>=9", "text": """
Wim has brought a cake. He made it himself. It has a slope to it.
comfort: What is it?
wim: It's a sponge.
comfort: It's a wedge.
She eats all of her slice. It plainly costs her something.
comfort: I'm still angry, Wim.
wim: I know. I'll bring a different one.
It's raining. He's halfway across the road before the door opens behind him.
comfort: You'll want this. It's been here since last winter, and nobody's claimed it.
It's an umbrella. It's brand new. It's still got the price on.
"""},
{"id": "postcard", "name": "Nine Pitches", "set": "wash", "cast": ["comfort"], "if": "sold_kid stay>=1 round>=9", "text": """
There's a postcard propped up on machine six. On the front it says GREETINGS FROM KINGSMERE and there's a picture of a car park.
\"Dear everyone. The sleep person says I sleep wrong. The food is good but it's all the same height. I got ten minutes for the seconds. I hit the post.\"
\"I still do the wall. They haven't got one, so I use the car park. Tell Wim they have a man who paints the grass. Paints it. With paint.\"
\"I'm warm.\"
comfort: That last part's to me.
Wim, when he's told about the paint, has to go and sit down.
"""},
{"id": "good_cup", "name": "The Folder", "set": "touch", "cast": ["kid"], "if": "kid_stayed kid_here round>=11", "text": """
kid: My mum came to the match. She's never been. She brought the folder.
kid: The Kingsmere one. She's taken all their stuff out. It's got my match reports in now, off Juno. She writes them down off the radio.
? Was she proud?
	kid: She said I should've passed.
? Did you see her?
	kid: You could hear her. She was the one shouting \"PASS\".
kid: It's a really good folder.
"""},
{"id": "meter", "name": "Reading the Meter", "set": "night", "cast": ["comfort", "wim"], "if": "over round>=1", "text": """
The season's first match under the lights is over, and the ground's empty, and the lights are still on.
comfort: Do you know what that costs an hour?
wim: I'll turn them off.
comfort: I didn't say that. I asked if you knew. I know. I've got it written down.
She sits down. Row C. After a while he sits down too, with a seat left empty in between.
comfort: Ten more minutes.
"""},
{"id": "one_bugle", "name": "A Private Capacity", "set": "touch", "cast": ["pell", "tove"], "if": "over round>=3", "text": """
There's a man in the corner with the Eleven. He's wearing a tie, and a club scarf over it, tied with great care.
pell: I am here in a private capacity.
tove: He's brought a BUGLE!
pell: One bugle is permitted. I have always thought it was a shame that nobody took it up.
if bugle=wide
	pell: It is narrower than yours.
if bugle=saltmarsh
	pell: Saltmarsh have written to say they are ready when we are.
? Can you play it?
	pell: No.
	He can't. It's extraordinary. Two pigeons leave the roof and don't come back.
? What does the office say?
	pell: The office is closed on Saturdays. I hadn't noticed, until recently, that it was closed on Saturdays.
"""},
{"id": "ordinary_seat", "name": "Row C, Seat 9", "set": "stand", "cast": ["holt"], "if": "over round>=6", "text": """
There's a man in a very good coat in row C, by himself, eating a pie out of a paper bag.
holt: I bought a ticket. I queued. Do you know I haven't queued for a football match since I was a boy?
? How is it?
	holt: Cold. The pie's burnt my mouth. I can't see one of the corners, and there's a goose shouting at me.
	holt: It's marvellous.
? Kingsmere are at home today.
	holt: They are. They'll be all right. They've got nine pitches.
"""},
{"id": "inga", "name": "Saint Agnes", "set": "touch", "cast": ["tove"], "if": "over round>=8", "text": """
tove: I went up to see Mum. She didn't know me today. That's all right, she was in a good mood. She thought I'd come about the piano.
tove: And I was going, and I'd got my coat on, and she started doing it on the tray. The drum.
tove: And she got to the end. And she SANG it.
\"{line}\"
tove: Yours. She sang yours. She thinks it was always that.
Tove hits the drum, once, not very hard.
tove: So I suppose it was.
"""},
{"id": "champions", "name": "Another One", "set": "touch", "cast": ["comfort", "juno", "wim"], "if": "champions over round>=1", "text": """
There's a new line in the League's book, and it's yours, and it's only ever been written once.
juno: Champions! Of everything! I've run out of roof!
comfort: I've had to buy a second ledger.
wim: It's got a bit worn, round the middle. Where they were all jumping about.
? Can you fix it?
	wim: I could.
	wim: Might leave it a week.
? Sorry, Wim.
	wim: Don't be sorry. That's what it's for.
"""},
]
