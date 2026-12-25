class_name Act1
## Division 5. Push and Lift.
const TITLE := "Push and Lift"
const SCENES := [
{"id": "key", "name": "The Key", "set": "gate", "cast": ["wim"], "round": 0, "text": """
The key came in a biscuit tin, wrapped in a page of old racing news, with a note in your grandfather's square carpenter's hand.
\"To whoever is foolish enough. Push and lift. Anselm Rook.\"
wim: It's push and lift.
wim: Everybody pushes. Then they swear at it. Then they come and find me.
You push. You lift. The gate to Tallow Lane swings open as if it had only been waiting to be asked properly.
wim: You'll be Anselm's grandchild. You've got his hands. Let's hope you've got somebody else's head for money.
wim: Wim Tarrant. I cut the grass.
? How long has it been shut?
	wim: {Years} years in May.
	wim: They locked up on the Monday. I said I'd just finish the edges.
? If it's shut, why is the grass so short?
	wim: Nobody told the grass.
	wim: I come Fridays. It's four hours if you do the edges.
wim: What are you calling it, then? The old name's rusted off the arch.
you: {club}.
wim: Hm.
wim: It'll fit. If the painter breathes in.
@ sound honk
Something white and furious comes round the end of the stand, sees you, and honks.
wim: That's not my goose, before you ask. It's nobody's goose. It walks up and down that line all day and shouts when it thinks somebody's offside.
wim: It's always wrong. We call it the Linesman.
? It can stay.
	@ flag goose welcome
	@ trust wim 1
	wim: I'll tell it you said so. It won't thank you.
? It can't live on a football pitch, Wim.
	@ flag goose tolerated
	wim: Right you are. You tell it, then.
	You look at the goose. The goose looks at you.
	You decide to raise it another day.
wim: There's eighteen lads coming at ten. They answered a card in the baker's window. Some of them own boots.
wim: First match Saturday. I'd roll it flat for you, only the roller sank.
"""},

{"id": "count", "name": "Click", "set": "gate", "cast": ["wim"], "round": 1, "text": """
Everybody has gone home. Wim stands at the little gate to the stand with a steel counter in his hand, the kind that clicks.
if was_home
	wim: {crowd}.
	? You counted them?
		wim: Somebody has to.
	? That's not bad, for a first go.
		wim: No. It's not bad. That's how it starts.
else
	wim: Nobody. We were away.
	wim: I counted anyway. You get in the habit.
wim: Eight hundred's the number for that stand. Not eight hundred and one.
? What happens at eight hundred and one?
	He looks at the stand for a while.
	wim: You have to send somebody home. They don't like it.
? We're a long way from eight hundred.
	wim: That's what he said. \"We're a long way from eight hundred, Wim.\"
	you: Who said?
	wim: Mind the third step. It's loose.
wim: If they come, and they'll come if you win, I shut this gate at eight hundred. I don't care if it's the mayor. I don't care if it's my sister.
He goes in underneath the stand with a torch. You hear him knock twice on wood, and then wait, as though something might answer.
"""},

{"id": "laundry", "name": "Thirty-five Socks", "set": "wash", "cast": ["comfort"], "round": 2, "text": """
The kit has come back from the launderette folded into eighteen perfect squares. There's an invoice on top. The invoice is also a perfect square.
You go round to pay it.
comfort: You'll be the new president. Sit down. Not there, that's whites.
comfort: Comfort Osei. I own nine machines, of which eight work, and I hear you need a treasurer.
comfort: I charge nothing. In return I see every receipt. If somebody buys an orange, I want to meet the orange.
? You're hired.
	comfort: Let me finish. You've heard my name. You haven't understood it yet.
? Why would you do it for nothing?
	comfort: Because I'd like to see it done properly, once, in front of everybody.
comfort: My father was Ebenezer Osei. He was treasurer of this club on the night the lights went out.
comfort: People will tell you he forgot to pay the electricity. They'll tell you quite soon. They like to be first.
@ fact unpaid
? Did he forget?
	comfort: He ironed his shoelaces.
	comfort: No. He did not forget. I've never been able to prove it, and there you have the whole of my life. Mind the whites.
? That was a long time ago.
	comfort: It was last Tuesday. Ask anybody.
There's a board by the gate where the club's officers are listed. At the moment it says GROUNDSMAN, W. TARRANT, and under that, in chalk, GOOSE.
? Paint her name on it. TREASURER, C. OSEI.
	@ flag treasurer painted
	@ trust comfort 2
	@ fans -20
	comfort: In paint?
	you: In paint.
	She straightens a pile of towels that was already straight.
	comfort: You'll lose people over it.
	comfort: ...Thank you.
? Leave it off for now, until people have seen her work.
	@ flag treasurer quiet
	@ trust comfort -1
	comfort: Very sensible. My father was sensible.
	She says it quite pleasantly. It's the pleasantness you remember on the way home.
comfort: Now. You sent me eighteen players and thirty-five socks.
comfort: I'd like you to think about that.
"""},

{"id": "roof", "name": "Above the Tumble Dryers", "set": "roof", "cast": ["juno"], "round": 3, "text": """
There's a ladder up the back of the launderette with a sign on it that says NO. At the top is a girl in headphones, holding a coat hanger up to the sky.
juno: Hold this. Higher. Don't breathe on it.
juno: ...and that was the shipping forecast, which I made up. You're listening to Roof Radio, live from above the tumble dryers.
juno: I'm Juno. I do your matches. I've done all of them. You're welcome.
? Is this legal?
	juno: It's very local.
? How many people listen?
	juno: Nine! Ten if the wind's right. One of them's a lighthouse keeper and he thinks we're a weather station.
juno: Look, though. You can see it from up here.
Over the roofs, over the wall of Tallow Lane, the old scoreboard is standing with its plates still hung. {score}. Seventy-one minutes.
juno: I was minus six. Everybody else in this town was there. And I've asked all of them, and they've all got the same story, word for word.
juno: \"Floodlights went out, seventy-first minute. Osei never paid the bill. League gave it to Kingsmere. Club was dead by June.\"
@ fact board
@ fact given
juno: Word for word. Which is weird, isn't it? Nobody remembers anything word for word.
? So what do you think happened?
	juno: I think nobody asked.
	@ trust juno 1
? Maybe it's word for word because it's true.
	juno: Maybe. My nan's got a story like that. She was never in the navy.
if flight
	juno: And there's a thing they all leave out. There was a shot. Somebody hit it, and the ball was in the air when the lights went.
	juno: So where did it come down?
else
	juno: And there's a thing they all leave out. There was a ball. It was in play when the lights went.
	juno: So who's got it?
"""},

{"id": "eleven", "name": "The Eleven", "set": "touch", "cast": ["tove"], "round": 5, "text": """
They turn up forty minutes before anybody else, with a drum the size of a paddling pool. You count them. There are eleven.
tove: Same as on the grass! If one of ours gets a cold we feel it in midfield.
tove: Tove Lind. We're the Eleven. We sing. You'll get used to it by about February.
They do it for you there and then, in an empty ground, as loudly as they can.
\"Down Tallow Lane when the evening comes, / With a drum for a heart and a heart for the drums,\"
\"We sang in the rain and we sang in the snow, / And when they tell us it's time to go...\"
@ sound drum
And there it stops. The drum goes on by itself for four beats. Then that stops too.
? What's the last line?
	tove: Nobody knows!
? Is that the end?
	tove: That's where it stopped. So that's where it stops.
tove: My mum wrote it, the week of the big match. She was keeping the last line for a surprise. She'd sing it first, and then everybody would, and that's where the whole stand jumps.
tove: Then the lights went.
tove: She's up at Saint Agnes now. She doesn't always know my name. She knows the drum part. She does it on her tray.
She gives the drum a wipe with her sleeve.
tove: So! We want the corner by the scoreboard. Standing. Every week, same spot. What do you say?
? It's yours. Nobody should pay to sing.
	@ flag corner free
	@ fans 60
	tove: You've just made eleven friends and an enemy of everybody who lives within a mile.
? It's yours, at the normal price. I've got a roof to mend.
	@ flag corner paid
	@ cash 1200
	tove: Fair! We'll complain about it in song.
"""},

{"id": "wick", "name": "Eleven Hundred Pies", "set": "wick", "cast": ["gus"], "round": 6, "text": """
The Wick has stood on the corner since Tallow Lane made candles. There's a photograph over the bar of three thousand people, and not one of them is looking at the camera.
gus: On the house. That's not generosity, it's the end of the barrel.
gus: Gus Marlow. My old man had this place, on the night. He'd ordered eleven hundred pies. You know what you do with eleven hundred pies and no last nineteen minutes?
? Eat them?
	gus: For a month. I was fourteen. I still can't be left alone with gravy.
? Give them away?
	gus: He did. And then people came in shouting for their ticket money, because the pub was open and the club wasn't. He gave them that too.
	gus: He never got straight after. He just got smaller.
gus: People lost out, you understand. Real money. The club paid back three thousand one hundred and twelve tickets, and then there wasn't a club.
gus: And now I hear there's an Osei doing your books.
? She does them twice, for nothing.
	@ trust comfort 1
	gus: So did he. That's what they said about him, too.
? If you've a complaint, the launderette's open till eight.
	@ trust comfort 1
	gus: I wouldn't know. I send my tablecloths to Eastvale.
	you: That's an hour away.
gus: Look, I've nothing against her. I drive my washing to Eastvale, that's all. Forty minutes each way, every Monday, since I was old enough to hold the wheel. It's nothing personal.
He sees your face, and goes to change a barrel that you're fairly sure was new.
"""},

{"id": "thirds", "name": "Their Thirds", "set": "touch", "cast": ["captain"], "moment": "kickoff", "if": "kingsmere_next", "text": """
Kingsmere's third team has come in Kingsmere's first-team coach. It has a coffee machine. Some of your lads have gone out to look at it.
captain: They've got their names on their bibs, boss.
captain: Did Wim tell you? First job I ever had was here. Ball boy. I was {captain_then}. They gave me a coat that came down to my boots.
? What was it like?
	captain: Loud. I'd never heard anything that loud.
	captain: I've been trying to hear it again ever since, if I'm honest. That's more or less my career.
? Which end were you?
	{captain} bends down and ties a lace that was already tied.
	captain: The far one. It was dark.
	captain: Anyway.
captain: Third team or first team, that's the shirt. Come on.
"""},

{"id": "police_horse", "name": "Regulation 12", "set": "registry", "cast": ["pell"], "round": 9, "text": """
A letter comes from the League. The envelope has been addressed with a ruler.
pell: Dear President. It has come to the League's attention that a goose has been present on the field of play at each of your home fixtures.
pell: Regulation 12, paragraph 4. \"No animal shall be admitted to the playing area, other than a police horse.\"
pell: Please confirm in writing whether the goose is a police horse. Yours faithfully, E. Pell, Registrar.
? Reply: it's a member of staff.
	@ flag goose_job staff
	pell: Dear President. Thank you for the enclosed contract of employment. I note that it has been signed with a foot.
	pell: I have filed it under Officials.
? Reply: it's a very small police horse.
	@ flag goose_job horse
	pell: Dear President. I have consulted the police. They are not missing one, but would like to see it.
	pell: I have filed it under Horses.
? Just pay the fine.
	@ flag goose_job fined
	@ cash -200
	pell: Dear President. I enclose a receipt. In thirty years nobody has ever simply paid. I had to look up how to write one.
pell: P.S. I see that your ground is Tallow Lane. I was there once, when I was young. I wondered if the scoreboard was still up.
pell: That is not an official question.
"""},

{"id": "up_one", "name": "Nothing Wrong With Them", "set": "touch", "cast": ["wim", "comfort", "tove", "juno"], "round": 14, "moment": "summer", "if": "up", "text": """
Somebody has put up trestle tables. Somebody has made a cake in the shape of a number four. You're going up.
tove: FOUR! We've got a cake! It's a FOUR!
comfort: I've costed the cake. It's within budget.
juno: This is Roof Radio, live from the actual grass, and I'm not going to cry, because it does something to the microphone.
Wim is a little way off by himself, with his head back, looking up at the floodlights. They've stood dark so long that there are jackdaws nesting in two of them.
? Could they ever work again?
	wim: Nothing wrong with them. Never was.
	He hears himself say it.
	wim: The bulbs, I mean. The bulbs'll be all right.
? Come and have some cake, Wim.
	wim: In a minute.
	wim: Nothing wrong with them, you know. People think they broke.
	He seems to feel he's said a good deal, and goes to look for a corner flag.
Behind him the scoreboard still says seventy-one.
"""},
]
