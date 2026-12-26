# The Last Nineteen

The story of Hometown, from Division 5 to Division 1. This page is the design. [SCRIPT.md](SCRIPT.md) has every line.

## In one paragraph

A title match stopped in the 71st minute when the floodlights went out. The town blamed the treasurer, the title went to the other side, and the club died. Twenty-three years later you inherit the key to the ground. As you climb five divisions, you find out who turned the lights off and why, and then you play the last nineteen minutes.

## What the player does

| Part | What happens |
| --- | --- |
| Opening | You play the old club against Kingsmere, from 64 minutes at 1-1. In the 71st minute there is a crack, a clunk, and the dark. Your score, and the spot your last shot came from, are saved |
| Five acts | One act per division, 42 scenes, told between matches. Most have a choice |
| Small scenes | 25 short ones that answer what you do: a new stand, three defeats in a row, a 4-0 win, staying in one division |
| Finale | Your own team plays the same match, from the same minute, the same score and the same spot. About five minutes long |
| After | The lights work. Some home matches are evening matches, the scoreboard counts, and people have new things to say |

Two smaller things run through the season. Juno talks over your matches on Roof Radio and reacts to what happens. Before some matches somebody asks a favour, such as "score in the first 20 minutes", which pays a little if it comes off.

## The truth

Do not give this away in the README, in screenshots or in the first two acts.

1. Anselm Rook, your grandfather, was club president and a carpenter. He built the stand and wrote on its beam GOOD FOR 800.
2. On the night, the last of the season, he opened a second gate because he could not turn people away. Fifteen hundred were on the stand.
3. The Eleven had a new song. On its fifth line everybody jumps. On the fourth line the beam cracked.
4. Wim Tarrant, the groundsman, was underneath with four seconds to think. A shout would have started a rush for one staircase. He turned off the lights, because people stand still in the dark. They lit matches, held hands and walked down. Nobody was hurt.
5. By Monday the town had decided that Ebenezer Osei, the treasurer, had not paid the electricity bill. He had. Wim and Anselm let it stand, for a day, then a week, then for good.
6. Ebenezer checked his sums every Sunday for nineteen years, looking for a mistake to say sorry for. The receipt was in his coat, on the hook behind him.
7. Anselm wrote him a letter and hid it in the scoreboard, behind the number one.

So there is no villain. A brave act and a cowardly one happened in the same night, to the same people. The question of the story is not who did it. It is what you owe somebody once you know.

## The five acts

| Act | Division | What it is about | What you learn |
| --- | --- | --- | --- |
| 1. Push and Lift | 5 | Opening the gate and meeting the town | Everybody tells the same story in the same words |
| 2. Paid in Full | 4 | Comfort Osei and her father's name | The bill was paid |
| 3. Fourteen Seconds | 3 | Juno's tape, and two keys | Somebody turned the lights off by hand: Wim or your grandfather |
| 4. Good for Eight Hundred | 2 | Wim's confession, and Wednesdays | Why. And that Regulation 19 lets you finish the match |
| 5. The Last Nineteen | 1 | Getting ready | Where the ball went, what Anselm wrote, and what comes after the fourth line |

Each act ends with promotion. Losing, going down or staying three seasons never locks the story: it waits, and the small scenes fill the gap. A club that is promoted before an act has finished gets the missing scenes at its next visits.

## The people

| Who | Wants | Way of talking |
| --- | --- | --- |
| Wim Tarrant, groundsman, 71 | To say it once, and keep cutting the grass | Short. Talks about grass when he means people |
| Comfort Osei, treasurer | To see it done properly, once, in front of everybody | Exact. Jokes with a straight face. Counts things |
| Juno Baek, Roof Radio, 17 | To know | Too fast, two volumes, always early |
| Tove Lind, leader of the Eleven | The end of her mother's song | Loud and kind |
| Your captain | To find out if it went in | Dry. Changes the subject |
| The kid from your academy | To play here when it is full | Polite. Honest a moment late |
| Gus Marlow, landlord | Not to have been wrong | Never answers the question he was asked |
| Mr Pell, League registrar | For the column to add up | Letters. Regulations. A P.S. that is the real letter |
| Casimir Holt, Kingsmere | To know what his medal is for | Formal, tired, fair |
| The Linesman | Offside | Honks |

The captain is Samuel Okoro, the postman, who was eight that night. The kid is the first player you sign from the academy, so the name, face and number are yours. If you sell the kid to Kingsmere, the kid turns up in Kingsmere's team in Division 1.

Three more people belong to the second plot: Edith Marlow, who chairs the committee and is Gus's aunt, Priya Raman of the Gazette, and Harlow Vane. Juno's brother Minho and Comfort's nephew Malik play for you.

## The second plot: who owns the ground

The old club borrowed money to pay back 3,112 tickets. Harlow Vane has bought that loan, and with it the ground, and wants to build flats. He takes rent until you buy the four parts back. This is in `story/plot.gd` and never waits for the main story, or the other way round. In the first season its scenes use the rounds that Act 1 leaves free, and a test keeps them apart.

Vane is a rival, not the answer to the mystery. He does not know what happened on the night, and nobody should suggest that he does.

## Choices

No choice is a mistake, and none can lose the ending. Each one is remembered by somebody.

| Choice | Where it comes back |
| --- | --- |
| The goose may stay, or may not | It stays. It walks the line in every home match and honks late at offsides, or at nothing. Wim remembers what you said |
| Paint the treasurer's name, or wait | Comfort's trust. If you wait, you paint it yourself in Act 2. Holt takes his hat off to it |
| The shutter: scrub, paint, or ask at the pub | What Gus and Comfort say over the tablecloths |
| The receipt: at the gate, or hers to show | How the pub finds out |
| The kid: let go, or keep | Who is in the coat when Kingsmere come, and a postcard or a folder |
| The tape: play it, hold it, or take it round | What the crowd does when Wim speaks |
| Who tells Comfort | How she greets you both |
| The name of the stand | It is written on the stand |
| Who puts the lights on | You see it at the start of the finale |
| The last line of the song | The crowd sings it in the finale, and it is the song from then on |

Winning, drawing or losing the last nineteen gives three endings. All three finish the match, and that is what the town wanted.

## The song

> Down Tallow Lane when the evening comes,
> With a drum for a heart and a heart for the drums,
> We sang in the rain and we sang in the snow,
> And when they tell us it's time to go...

The fifth line is the player's.

## Rules for writing more

- The story reads results. It never changes them. Nothing here may touch `sim/`, except by starting a match part-way through.
- A scene is one place, one thing that changes, and at most two choices. Read it aloud. If it takes more than a minute and a half, cut it.
- People do not say what they feel. They talk about grass, socks, stamps and pies.
- The joke comes from who somebody is, not from a reference.
- Every object is used twice: the coat, the sock, the counter, the third step, the plate with the number one.
- Say "you" for the player. Never say whether the player or the kid is a man or a woman. The captain was a ball boy, and is "the captain" or a name.
- A line has room for 330 characters. Shorter is better.

## How it is built

| File | Job |
| --- | --- |
| `story/act_1.gd` to `act_5.gd` | The main scenes, as plain text with choices |
| `story/small_scenes.gd` | The ones that react |
| `story/screenplay.gd` | Reads the text. Its first comment explains the format |
| `story/story.gd` | Decides what plays next and remembers what you did. Saved with the club |
| `story/plot.gd`, `quests.gd` | The second plot, and the players' own chapters |
| `story/facts.gd`, `cast.gd`, `song.gd`, `radio.gd`, `favours.gd` | The notebook, the people, the song, the commentary, the favours |
| `view/story_stage.gd`, `figure.gd`, `person.gd`, `goose.gd` | The places and the people in them |
| `view/last_night.gd` | Both halves of the abandoned match |
| `ui/story_scene.gd` | The dialogue screen for the main story. `ui/story_screen.gd` is the one for the second plot and the players |

To add a scene, add it to an act or to the small scenes, then run `tests/run.sh` and `tools/script.gd`. The tests read every scene with every choice, and fail on a name, a flag, a fact or a place that does not exist.
