# Maintainer feedback

What the maintainer asked for after
playing, kept here so none of it gets
lost. Each point keeps their words, then
what was decided and where it stands.
The order of work is in
[the roadmap](ROADMAP.md).

## Build 27 (2027-01-02)

Played on `v0.18.0`, a new story. The
maintainer agreed to all of it
(2027-01-02), in two pull requests:
0.18.1 for turns that can be relied on
(3, 4, 9 to 13 and the faults at the
end), then 0.19.0 for how it looks (1, 2
and 5 to 8). A player's report never goes
in this repo, which is public, nor do
details of their story: only the app's
faults are noted here. Built in 0.18.1:
3, 4 and 9 to 13, and the faults at the
end. How:
- A turn belongs to the app, not its
  screen (`Desk`, `LiveTurn`): it goes on
  while the player looks elsewhere, each
  story has its own, and each keeps what
  was typed.
- A lost connection, or two minutes with
  nothing heard, is tried again by itself,
  twice at most, from the last saved step.
  Away from the app, it waits for the
  return. A turn cut off as the app closed
  goes on when its story opens, three
  times at most; offline, it waits up to
  two minutes for the connection.
- The story, its other screens and the
  list say what a turn is waiting for, and
  the report has it too.

Built in 0.19.0: 1, 2 and 5 to 8. How:
- The story keeps what it was written from
  (`Pitch`), shown under How it's told.
  Stories begun before don't have it.
- Skills has no screen of its own: layers
  and pools are bars on the character
  screen, with the skills under them, and
  the explanations are behind "How this
  works" at its end.
- The toolbar stays on the character,
  journal and How it's told, and swaps one
  for another. How turns went, opened from
  the Journal, has only Back.
- Rolls, harm and falls are cards, which
  roll in once as a turn plays (not with
  Reduce Motion).
- A foe's line says dead only if the
  narrator marked the blow as one that
  would kill in plain sight (`mortal`);
  otherwise down. A friend is only ever
  said to be down.
- What's shot or thrown lands on whoever it
  hit, or in the spot a miss ends up in
  (`Landing`). It breaks on 1 in 6 misses
  and half the hits, never if it's sturdy
  (a knife), and the card says what broke.
- Not tried with ChatGPT yet: whether the
  narrator says where a shot lands, and
  marks a killing blow.

1. **Rename a story.** Proposed: Rename
   next to Delete, on a long press in
   the list.
2. **See a story's prompt**, "whether my
   own or surprise me". The app doesn't
   keep it once the story begins.
   Proposed: keep the idea (or that it
   was a surprise, and what it drew on)
   with the story, from then on.
3. **Turns screen.** "Doesn't need to
   mention 0.7.0." Proposed: drop it.
4. **Leaving the app mid-turn.** "I
   imagine it fails? Does it get queued
   back up on re-entry?" It fails once
   iOS suspends the app, and waits for
   Finish turn. Proposed: ask iOS for
   background time, and finish the turn
   by itself on return.
5. **Layers as bars.** Proposed: a bar
   each, with the number kept.
6. **Skills and character together**,
   better looking, "less explanations I
   think". Proposed: one screen, the
   footers gone or behind an info
   button.
7. **Journal and settings from the
   character page**, without going back.
   Proposed: the story's toolbar stays
   on all of its screens.
8. **Rolls, kills and arrows.** Rolls
   and checks "could be animated, and
   more aesthetically pleasing". "It
   also wasn't clear whether a kill
   happened, I had to ask", but "maybe
   that's giving away too much info?"
   The app knew: the target had nothing
   left in any layer. Proposed: a card
   per roll, and a line for a foe who
   falls: dead if the character can
   tell, down if not. "Would it be
   possible to recover arrows? Or do
   they get 'damaged' on hit?" Nothing
   covers it: a shot arrow is gone.
   Proposed: it stays where it landed;
   a miss is mostly whole, a hit may
   break it, and the app rolls for it.
9. **Backing out of a story stops the
   turn.** "Can it just continue writing
   in the background while the app is
   open?" It does go on, but the screen
   that comes back doesn't know and
   offers Finish turn, which starts a
   second try beside the first.
   Proposed: turns belong to the app, not
   the screen, one at a time per story.
10. **Debug info for a turn that isn't
    done.** "It felt like the app got
    stuck. I tried it again and it took
    52 seconds." A finished turn's wait is
    in the report, but one still waiting
    shows nothing. The Joker
    works between turns, and no turn
    waits for it. A new turn can wait up
    to 30 seconds for the Keeper's
    sheets, and the screen says nothing
    then. Proposed: keep when a request
    was sent and last heard from, say
    what's being waited for, and give up
    on a silent one and try again.
11. **The last turn got stuck.** "It would
    be nice to see that the narrator is
    still writing while in the sub
    menus", and for a failed turn's
    words to persist, "independently for
    each story". Proposed: both, with
    the box's words kept per story too.
12. **Two stories at once.** "If turns
    take a while to write it would be
    cool to be able to jump across
    them." Proposed: comes with 9, and
    the list shows which is writing.

13. **Fewer suggestions than asked for.**
    "My setting is at 3 but at some point
    it only started showing 2." The
    narrator is never told how many to
    give, only four at most, and the app
    shows what it gets. Proposed: ask for
    four every turn.

Faults found besides, to fix:
- **Paid twice.** A reward handed over can
  stay with its giver or in the place, so
  a search could find it again.
- **A garbled name.** The app takes an
  item's name with stray machine text in
  it. It should refuse names like that.
- **A cut name.** A layer's name was cut
  mid-word at 40 characters. To fix.

## Build 26 (2027-01-01)

Played on `v0.17.0`, all ten steps of
[the plan](GAME.md) at once: 11 turns of
"The Big Dip", on a boardwalk. The
maintainer agreed to everything proposed
below, in one pull request: 0.18.0
([roadmap](ROADMAP.md), PR 7k).

1. **The arrows.** "Arrows are working
   correctly!" One thing left: at the
   very bottom, opening the keyboard
   hides the suggestions until down is
   tapped. "Whether or not the keyboard
   is open shouldn't impact the scroll."
   Proposed: a story at its bottom stays
   there as the keyboard opens.
2. **A place on the sheet.** The cotton
   candy stand's roof had a section on
   the Skills screen (High ground +2, Tin
   drum −2) and on the character's (Sheet
   metal, Wood frame, an earpiece). "Is
   that expected? What happens to these
   after you leave?" And its layers are
   "extraneous unless I try to attack it
   or destroy it". Not expected. Both
   screens list who travels with the
   character, and the app's own ledger
   put it there: whoever had no sheet
   and was given a thing joined the
   party, the roof too (most likely when
   the earpiece was left on it), and the
   Keeper then made it a sheet. The
   maintainer saw it go on leaving.
   Proposed: nobody joins by being given
   a thing, the app refuses `join` and
   `enter` for a place or a spot, and
   the narrator is told that only people
   and animals have sheets; what's left
   somewhere stays with the place's spot.
   To check: whether the earpiece is
   still there on going back.
3. **A weakness.** Terrible poker face,
   −2. "Is there any way to 'work on it'
   or improve it?" Yes: the narrator can
   raise any number, a weakness's too, a
   point or two at a time, for practice,
   a teacher or a hard lesson. Nothing
   in the app says so. Proposed: the
   Skills screen says it, and the
   narrator is told that working on a
   weakness counts.
4. **The judge.** "I'm not sure the
   character should know about the
   'judge'?" The character screen's text
   under Layers names it. Proposed: say
   it in the story's terms there. The
   Turns screen, which shows how the app
   works, keeps the word.
5. **Load.** "Could be shown as a
   circular progress bar? Like in one
   hundo? Individual line items could be
   more aesthetically pleasing." Wanted;
   the look of the rows is to be drawn
   and shown to the maintainer.
6. **The asterisks.** "What do the double
   asterix mean around places? Like known
   exits?" Nothing: the narrator marks
   words as bold, and the app shows the
   marks. Seen on build 25 too. Proposed:
   the narrator writes plain text, and
   the app drops any marks left.
7. **How long a thing lasts.** An
   invisibility cloak said it takes ten
   minutes plugged in to recharge, but
   perhaps not how long it lasts, until
   the character asked. The rules for
   notes don't ask for it. Proposed: a
   thing that runs out says in its note
   how long it lasts and how it comes
   back, from the start.
8. **Turns.** "Not much disagreement with
   the keeper! And turn latency is pretty
   good!" 0 of 11 disagreed, none
   refused; typical wait 20 seconds,
   typical check 5 (19 and 4 on build
   25).

9. **Time between turns.** "I find myself
   reading and sorting through inventory,
   and it's lots of fun! So there's a lot
   of dead time it seems between turns."
   The background work starts as soon as
   a turn ends. No change proposed: more
   of it would use more of the plan.
10. **An error.** A suggestion stopped
   with an error once; discarded, and the
   next turns worked. "Is it worth adding
   some more debug info while the app is
   still in development? Maybe something
   to export that you could look at?" The
   cause isn't known: a discarded turn
   leaves no trace, and the Turns screen
   doesn't count it. A suggestion is sent
   the same way as typed text. Proposed:
   keep each failed or discarded turn's
   code and refused steps, and share a
   report of the story from the Turns
   screen, with no sign-in in it. It
   holds the story and its secrets, so it
   never goes in the repo, and the
   privacy page says what it is.
11. **Home and storage.** "I made my
   character 'go home' and found myself
   there." "Does that also mean I can
   generate extra inventory for myself
   that way?" "'home' might be a good
   place to be able to store inventory
   items safely." Things can be left in a
   place's spot already, but two things
   are missing: the app keeps the 24
   places last made that were visited and
   forgets older ones with what's in
   them, and no screen shows what was
   left where. Proposed: first, never
   forget a place that holds the
   player's things; then storage as a
   step of its own, with a list of what's
   stored where.

Seen in a screenshot, not asked for: a
look round's line runs whole sentences
together ("found A strip of pink tape
curls out from behind the sign., A soggy
cardboard corner…"). Proposed: each sign
reads as a sentence of its own.

## Build 25 (2026-12-27)

Played on `v0.7.8`: 12 turns of one
story, taking, eating, throwing away
and leaving things behind.

1. **The arrows.** "Arrows are working
   better now!" Two things left. "The
   up arrow, before the user has input
   any turns, could just scroll all the
   way to the top?" And down "scrolls
   all the way to the last suggestion
   correctly. But the whole area can
   scroll past it. As a result, down
   arrow ends up scrolling 'up' from
   that position." Status: PR 6g
   (0.7.9). Up with no message before
   goes to the story's first line (the
   "Story" label over it ends just off
   the screen), and down goes to a
   mark under everything, as far as
   the story scrolls. Not played yet.
2. **Inventory.** "The inventory
   management I think is a great
   component of this game. And it's
   working well between narrator and
   reviewer!" Things left behind "got
   caught by the reviewer I think and
   correctly removed from my
   inventory." "A big part of the game
   can be inventory and it's a selling
   point with the narrator and reviewer
   combo." The Turns screen: 3 of 12
   turns disagreed, all three revised
   by the narrator and then agreed; no
   step refused, no question; typical
   wait 19 seconds, typical review 4;
   the revised turns waited 39, 59 and
   62 seconds.
3. **More game.** "The story though
   needs more 'game', but it should be
   subtle since the combat system
   hasn't been designed yet. I don't
   think this game should have turn
   based combat with initiative and
   spell slots like DnD." Inspired by
   Skyrim's survival mode. Since
   agreed, with changes, in [the
   plan](GAME.md). Its first steps
   (strengths and rolls for several,
   0.8.0; damage and defense, 0.9.0;
   needs, 0.10.0; sheets for companions
   and foes, 0.11.0; death and after,
   0.12.0; what people hide, 0.13.0;
   places, 0.14.0; the Joker, 0.15.0;
   quests, 0.16.0; times of peace,
   0.17.0) are built, not played yet.
   - **Hunger.** "Over time your
     character gets hungry and needs to
     eat." "Eating it didn't do much of
     anything", only story. It adapts
     to the story as layers do: an
     android recharges a battery, a
     cyborg has two meters. "The more
     hungry you are should come at a
     cost", which depends on the
     character. "This also prevents my
     character from just sitting in a
     corner invisible forever."
   - **Rest.** "Not sleeping could have
     impact on how useful your skills
     are. At some point they have to go
     home and sleep. Or find an inn. Or
     set up camp." Some characters,
     like elves, may not need sleep.
   - **Heat and cold.** Any climate,
     "requiring the player to consider
     proper attire": fire against cold,
     "a fan that squirts water" against
     heat. A character may be immune to
     one or the other.
   - **Subtle.** "A drain of the
     resources equal to the amount of
     time past. A gentle nudge from the
     narrator, such as the character
     feeling peckish or their stomach
     grumbling. Or yawning."
   - **No layers?** "It also makes me
     think we don't need 'layers' in
     this game and this could stay a
     Novarena concept." A character
     reckless about the three needs
     "can 'die' and the 'story ends'.
     Same with combat."
   - **Combat without turns.** "Time
     slows down, not literally. Instead
     the player needs to start saying
     how they want combat to unfold."
     The narrator, the reviewer and if
     need be the judge "assess the
     'quality' of what the character is
     doing" from the character's
     abilities. Surrounded by a gang
     and choosing to fight, "they're
     probably going to die". "In real
     life fights end pretty quickly."
     Going invisible, sneaking up and
     making sure they're clear, "the
     kill can go through".
   - **Creativity over dice?** "This
     makes me wonder if we should move
     away from dice rolls and instead
     judge players for their
     creativity. Not fully
     deterministic, but a player being
     creative is rewarded with
     successful outcomes." Entering a
     place, the narrator sets up what's
     there (traps, a hidden hostile,
     hidden items) and may hint at it
     depending on the character's
     abilities, or reveal nothing. "A
     player that proceeds cautiously is
     rewarded."

## Build 24 (2026-12-27)

Played on `v0.7.7`: "plays pretty well".

1. **The arrows do nothing.** "The up
   and down arrows above the input box
   don't seem to do anything? I think
   'up' is supposed to take you to
   your last message. 'Down' is
   supposed to take you below the last
   next suggestion." They worked on
   build 13; PR #59 (0.7.1), which sent
   down to the last suggestion, passed
   the row to scroll to as a wrapped
   value, and the story's rows are
   found by a number or a text of
   their own. Status: PR 6f (0.7.8)
   scrolls by the row's own kind, and
   a UI test now checks that the story
   moves (before, it only tapped).
   Not played yet.

## Build 23 (2026-12-27)

Played on `v0.7.6`.

1. **Still British.** "Still got a
   British story first try. 'Mum'.
   Inventory has 'trousers'." The story
   was set on a terraformed moon, so
   the setting no longer drifted
   medieval; the English did. Nothing
   told the model which English to
   write, and a surprise story has no
   words of the player's to go by.
   Status: PR #69 (`v0.7.7-build24`).
   The narrator and the opening writer
   are told to write American English
   when the player's language is
   English or the idea doesn't show
   it, unless the player writes
   another kind. Not played yet.
   Noted, not agreed: telling the
   model the phone's language and
   region instead, which would also
   serve surprise stories in other
   languages.
2. **The turn box.** "A bit better,
   good enough for now." Status: left
   as it is. In dark mode the card is
   about the bar's shade and the
   outline carries it; lighter was
   offered, not asked for.
3. **The keyboard.** "Keyboard issue is
   still there", with a recording: the
   keyboard goes when the character
   opens, comes back on the way back
   and covers the turn box, and
   scrolling the story doesn't close
   it. Status: PR #69
   (`v0.7.7-build24`). The toolbar's
   screens open from buttons that put
   the keyboard away first, and any
   drag of the story puts it away.
   Never reproduced in the cloud
   session and no UI test types in the
   box, so only the phone can confirm
   it. Not played yet.

## Build 21 (2026-12-27)

Played on `v0.7.4`: two turns, eating
a cake each, which left none, as it
should.

1. **"Narrator corrected it".** "What
   does it mean that the narrator
   'corrected'?" "The way it reads
   makes it seem like the narrator
   correctly removed the second cake,
   but that the reviewer deemed it not
   removed." "I would like it to be
   less ambiguous since this view is
   more diagnostic." Status: PR #67
   (`v0.7.5-build22`). Each line on
   the Turns screen names who did
   what, and a revised turn says what
   the narrator revised. Kept on the
   phone only, which the maintainer
   asked about. A disputed turn hasn't
   been played since.
2. **The turn box.** "The custom input
   is hard to notice. I think it
   should be more prominent", like the
   box of a chat app. Status: PR #68
   (`v0.7.6-build23`), a card two
   lines tall; see build 23.
3. **Stuck typing.** "If you start
   typing out a custom turn, hit your
   character to check inventory, then
   go back, you get stuck typing and
   can't exit or see what you are
   typing anymore." Status: PR #68's
   fix didn't work; see build 23.
4. **Medieval and British.** "The
   stories tend to have a medieval
   British English vibe to them every
   time." "These stories work in so
   many contexts, fantasies, fictions,
   future past present." Status: PR
   #68 (`v0.7.6-build23`) draws the
   rules' examples from many kinds of
   story and says a story can be any
   time and place; see build 23 for
   the English.

## Build 17 (2026-12-26)

Played on `v0.7.1`.

1. **Out of usage.** With the plan's
   five-hour window used up, a new
   story said only "ChatGPT couldn't
   write that story. Try again." "Is it
   possible to know it's because of
   usage limit?" The app shows the
   usage message for status 429 and
   the plan-use code
   `subscription_sharing_usage_limit_exceeded`;
   this answer was neither, and the
   new-story screen showed no code, so
   what ChatGPT sent is unknown.
   Status: PR 5z (`v0.7.2`) shows the
   error's code under that message, as
   a turn does, and takes any code
   that names a usage limit, a rate
   limit or a quota as the usage limit
   (a guess at what the window sends).
   The code on screen is one of the
   app's own (`Diagnosis`): a provider
   code shows only if it is on the
   app's short list. Any other stays
   hidden, as it could carry anything,
   and shows as `ChatGPTError.failed.`
   plus the answer's status (0: the
   stream failed). So if it still says
   "couldn't write", the screen tells
   which kind of failure it was, not
   the new code itself.

2. **A turn stuck after its story.** "I
   take out my rice ball and start
   eating it": the story came, "then it
   waited a bit and then error'd out"
   with `ToolError.invalid`, leaving
   "Your last turn didn't finish". The
   story was saved, so the narrator had
   finished; what failed came after.
   Of the steps after it, only the
   review let a tool call that doesn't
   fit stop the turn (the correction
   and the judge already fall back), so
   the review's call is the likely
   cause; what it sent wasn't kept.
   Status: PR 6a (`v0.7.3`). A review
   that can't be used is asked for once
   more; if that one can't be used
   either, the turn is saved as the
   narrator told it, marked "Review
   couldn't be read". Each such answer
   (no tool call, two, or one that
   doesn't fit) leaves a note of what
   the review sent, on the Turns
   screen, kept even if the next try
   gets no answer at all. The Turns
   screen counts these turns apart:
   one no review read is neither agreed
   nor disagreed, and one the review
   disagreed with before it went unread
   still counts as disagreed.

## Build 20 (2026-12-26)

Played on `v0.7.3`.

1. **The review didn't work.** "The turn
   played out, but it seems like the
   review didn't work." The Turns
   screen showed why, for the review
   and the narrator alike: five tool
   calls refused, three `change` and
   two `report`, each `its use doesn't
   fit` (or `move`), each with
   `"who":""`. ChatGPT fills every
   field a change doesn't use: blank
   text, zeroes, an amount of 1, an
   unnamed skill. The app took a blank
   `who` for a companion with no name
   and refused the change, so nothing
   the character used was ever taken
   off, and the review was given up.
   This is also what stopped build
   17's turn, and likely build 13's.
   Status: PR 6b (`v0.7.4`). A change
   reads as if the filled-in fields
   were left out (`ToolEffect.plain`):
   blank text, an amount on a kind
   that takes none, a zero weight or
   `holds` on `describe`. A blank
   `who` is the character's own. A
   description that means a zero (a
   bag torn open holds nothing) names
   it in a new `zero` field, since a
   bare zero can't be told from a
   filled-in one.
2. **Slow.** "It's quite slow, from the
   start of 'Surprise me' to waiting
   for the turn narrator to the
   review. Any way to speed it up?"
   That turn waited 37 seconds over
   seven requests: the narrator's three
   refused changes and its ending, the
   review asked twice, each a full
   answer. With the changes read, the
   same turn is three requests. Status:
   PR 6b removes the wasted ones; what
   a clean turn then takes isn't
   measured yet. What to try after
   that is in the
   [roadmap](ROADMAP.md) under "Faster
   turns (to try)".

## Build 13 (2026-12-26)

Played on `v0.7.0`. Status of all
seven: PR 5y (`v0.7.1`), except 6.

1. **Stories, not adventures.** "The
   app is 'one very last story', but
   the app still talks about
   'adventures'." Every screen and the
   support pages now say story.
2. **Kit.** "It's not really clear
   what that means. I don't think
   anything in this app should require
   dnd knowledge." The step now reads
   "Checking your character has
   everything they need".
3. **Balanced.** "I don't think
   'balanced' fits." Now Reasonable,
   between Easygoing and Stubborn.
4. **Length.** "Maybe 'verbose'
   instead of 'rich'. And is there a
   better word other than 'standard'?"
   Now Brief, Medium, Detailed
   (verbose reads as too wordy;
   the maintainer can still pick it).
5. **Down arrow.** "Should go to the
   bottom of the suggested actions?"
   It does.
6. **Leaving while it begins.** "What
   happens to that chat request? Is it
   cancelled? Is it possible to
   recover it?" iOS suspends the app
   a few seconds after it leaves the
   screen and the connection drops, so
   the request fails and the form
   comes back with the idea kept.
   The answer is streamed and not
   stored by OpenAI, so it can't be
   fetched afterwards. Proposed, not
   built: ask iOS for background time
   (about 30 seconds) and write again
   by itself on return.
7. **An error right away.** "Doesn't
   seem like anything available for
   debugging to figure out what went
   wrong. For players the turn should
   always resolve." The turn hit
   `ToolError.invalid`: the narrator
   sent a tool call the app couldn't
   read, four times. What it sent
   wasn't kept, so the cause of that
   turn is unknown. Now each refusal's
   note quotes the call's arguments,
   and the Turns screen (Journal, How
   turns went) lists them per turn,
   the unfinished one first. After
   three refusals the narrator's next
   answer can only end the turn, and
   the review works out what the words
   changed.

## Build 12 (2026-12-22)

Played on `v0.5.19`. The maintainer
asked for all ten in one PR, "to
conserve Mac runners on CI" (PR 5u,
`v0.6.0`).

1. **Placeholder ideas.** "Perhaps the
   idea placeholders could pull from a
   list of a few pre-recorded
   possibilities?" Status: PR 5u.
2. **The sample adventure.** "Don't
   need the sample adventure anymore?
   At least not a button for it?"
   Status: PR 5u removes the button;
   the sample stays for tests.
3. **Begin and Surprise me.** "The UX
   of the buttons for begin and
   surprise me could be better."
   Status: PR 5u.
4. **Feedback while writing.**
   "'Surprise me' took about 44 seconds
   and offered no feedback while it was
   running. A player could interpret
   this as a crash or app hang. Is
   there a way to offer responsive
   feedback? Or perhaps transition to
   an animated 'writing your story'
   page that provides updates?"
   Status: PR 5u, a writing page that
   shows each step as it's reached.
5. **Tone, stubbornness and
   relationships.** "It would be nice
   to be able to tune a couple specific
   levels, included by 'surprise me'.
   Similar to how reasoning is tuned in
   this app. It would be 2 things to
   tune. One is seriousness, from
   chaotic, fun, serious, dark. Maybe
   that's not really a spectrum and
   more of a picker? It would change
   the way the prose is written. And
   then also 'strictness'/'leniency'
   setting. Should the player encounter
   very stubborn NPC who are unmoving
   and require convincing or force, or
   do the NPC more or less go along
   with the players ideas. It's doesn't
   make sense to track across the board
   either. It also gives way to another
   useful thing to track. Which is a
   per NPC record and relationship
   status. Whether it's a rival,
   acquaintance, sworn enemy, lover,
   etc." Decided 2026-12-22: set "per
   adventure": picked on the New
   adventure screen and changeable
   inside the adventure. Status: PR 5u.
6. **Length.** "Another tune on
   response length or wordiness would
   be nice too." Status: PR 5u, with
   point 5's settings.
7. **Jumping in the story.** "A button
   to go down to the most recent
   message. As well as up to the
   previous user message, would be nice
   to have." Status: PR 5u.
8. **On you and Inventory, again.**
   "The 'on you' and 'inventory'
   separation is still there and is
   still confusing." Decided
   2026-12-22: "One list", each item's
   place under its name. Status: PR 5u.
9. **Weight.** "The item 'weighs' could
   probably have an icon to standout."
   Status: PR 5u.
10. **Health.** "We haven't really
    designed a combat system yet so I'm
    not sure about 'health'. Maybe in
    this game health could work similar
    to layers in Novarena?" Decided
    2026-12-22: "Layers replace
    health": no health number; the
    character has only layers the story
    names, and losing the last is being
    out of the fight. Status: PR 5u.

## Build 11 (2026-12-21)

The first build played since build 10
(`v0.5.15`: PRs 5j to 5p).

1. **On you and Inventory.** "What's
   the difference between 'on you' and
   'inventory'?" On you: things with a
   place the story gave them (held,
   worn, sheathed, balanced on your
   head). Inventory: everything else
   you carry, in your pack. Both count
   toward your load. Asked as a
   question, so the names may not say
   it well enough. Status: answered;
   open whether to rename or explain
   them on the screen.
2. **Dice tab.** "The dice tab I think
   is not needed and can be combined
   with journal." Status: done in PR
   5s (`v0.5.18`): the journal ends
   with a Rolls section, and the dice
   button and screen are gone.
3. **Look around.** "Seems like 'look
   around' is not supported." The
   screen showed
   `subscription_sharing_unsupported_capability`:
   OpenAI doesn't let an app signed in
   with a ChatGPT plan use image
   generation. Status: Look around
   removed in PR 5r (`v0.5.17`);
   pictures would need another way to
   pay for them (an OpenAI API key),
   which nobody asked for.
4. **A turn that didn't finish.** "Why
   does this failure happen?" The
   screen said only "Couldn't finish
   that turn", which covers anything
   that isn't a sign-in, plan or
   outage problem: a dropped
   connection, a change the inventory
   refused (the narrator isn't told,
   so the turn stops), or an answer
   the app couldn't read. Which one it
   was can't be told from the screen.
   Status: PR 5q (`v0.5.16`) shows the
   error's code under the message (its
   kind, such as `LedgerError.missing`
   or `URLError.-1005`, each spelled
   out in `Diagnosis`; an error it
   doesn't know shows as `unknown`,
   never as its own text).
   PR 5t (`v0.5.19`): a step the app
   refuses (a change the inventory
   won't take, or a tool call it can't
   read) no longer stops the turn. The
   turn saves why, the narrator is told
   in its next request and corrects it;
   only the fourth refusal in one turn
   stops it, with the code as before.
   Which error the build 11 turn hit is
   still unknown: that build showed no
   code.

## Build 10 (2026-12-20)

Agreed order, one PR each: cleanup (1, 2,
8), kit check (4), story memory (6, 11),
companions (7), character tab and item
details (9, 10, with growth: skills
first, then item details), pictures
(3, 5, 10).

1. **Surprise me.** "A 'surprise me'
   button when creating a new adventure
   would be fun." ChatGPT invents the
   idea itself. Status: done in PR 5j
   (`v0.5.9`).
2. **Extra wording.** "Places that talk
   about chat writing the story and the
   app rolling the dice are extraneous,
   not necessary." Three places: under
   every story, under the idea box, and
   the support page. The plan notice
   stays: it's the disclosure the app
   has to show. Status: done in PR 5j.
3. **Look around.** "Asking for a view
   of what's going on would be great.
   Even better would be a 3d view, like
   a Google street view, but I'm not
   sure it can generate that." A picture
   of the scene, if the ChatGPT plan
   lets this app generate images (not
   checked yet). A walkable 3D view
   can't be generated; the closest is a
   360° panorama image. Built as the
   test: Look around, under an
   adventure's story, asks ChatGPT for
   one picture of the scene through the
   image tool of the same sign-in, and
   shows it or the error it got. The
   picture isn't kept yet. Whether the
   plan allows it is only known once
   it's tried on a phone: other apps
   that sign in the same way report it
   works, but that's their word, not a
   test here. Status: PR 5p
   (`v0.5.15`). Tried on build 11: the
   plan refuses it (see build 11,
   point 3), so it was removed in PR
   5r (`v0.5.17`), and the character
   viewer
   (5) and item images (10) can't be
   built this way either.
4. **Check the starting kit.** "Is there
   also a second model call that
   verifies the starting inventory? One
   thing that the MCP does nice is
   provide a comprehensive starting
   inventory, down to the underwear. A
   judge could check that it's
   comprehensive or if anything is
   missing." Today there's none: the app
   only refuses broken kits. A second
   call reviews the kit and adds what's
   missing. Status: done in PR 5k
   (`v0.5.10`).
5. **Character viewer.** "You could save
   a version that you like or ask to
   generate a new one." A portrait to
   keep or redraw. Status: with
   pictures (3).
6. **A log of who and what you met.**
   "In addition to inventory, a log of
   people, animals, and important things
   you encountered would be nice to
   have." The app keeps it and sends a
   short version with every turn, which
   also gives the story a memory (11).
   The Journal (the book button in an
   adventure) lists them by kind, each
   with the narrator's note, updated as
   the story goes. Status: done in PR 5l
   (`v0.5.11`).
7. **Companions' inventory.** "Managing
   inventory for followers and allies
   would be nice too." Allies carry
   their own items under the same
   ledger rules. The narrator brings
   someone into the party or out of it,
   and adds, uses and moves their
   things by name; handing something
   over takes it from one and gives it
   to the other in one change. The
   Character screen lists each
   companion and what they carry. You
   manage it by playing ("give Bram the
   rope"), as with your own things.
   Status: PR 5m (`v0.5.12`).
8. **No daily reminder.** "The daily
   reminder is not needed." Removed with
   its notification code and its
   Settings row. Status: done in PR 5j.
9. **Skills tab.** "Another tab for your
   character's skills, remaining uses
   for the day, abilities, passives,
   etc." This is growth (roadmap) taking
   shape. The maintainer's answers on
   2026-12-20:
   - Where skills come from:
     "Story-driven". ChatGPT writes them
     from the idea at the start, then
     adds or changes them as the story
     earns it.
   - Uses per day: "I think multiple
     shared pools. Magic spells may pull
     from a mana pool. Athletic feats
     can pull from stamina. That sort of
     thing".
   - Growth: "Narrator awards it". When
     the story earns it, ChatGPT raises
     a capacity or grants an ability;
     the app records and shows it.

   Built so: a Skills screen (the
   sparkles button) lists the
   character's pools with what's left
   of each, then abilities, skills and
   passives, each with a note and what
   a use takes. The story names the
   pools (up to 6). An ability's use is
   spent from its pool, and the app
   refuses one the pool can't pay;
   rest restores pools; growth makes a
   pool larger or adds, changes or
   removes a skill (up to 30). A new
   adventure starts with the skills and
   pools that fit the idea, and not
   every character has pools.
   Status: PR 5n (`v0.5.13`).
10. **Item details.** "Equipment could
    have info, relevant notes,
    abilities, weight, maybe even
    generated images." Notes, abilities
    and weight first; images with
    pictures (3). On weight, the
    maintainer's answer on 2026-12-20:
    "I think being encumbered should be
    a thing, you can't just carry
    everything. Until you get a bag of
    holding or something like that".
    Built so: each item can have a
    note (what it is, what it can do),
    a weight, and how much more you can
    carry with it (a pack, a bag of
    holding). The Character screen
    shows them, and your load against
    what you can carry. Over that, you
    are encumbered: the narrator is
    told to make it matter (slow,
    clumsy, harder rolls) and to have
    you drop, stow or hand something
    over before taking more. The app
    counts and shows the load but
    doesn't block a pick-up itself: a
    refused change fails the whole
    turn, which would be worse than a
    narrator's slip. Item abilities go
    in the note for now. Status: PR 5o
    (`v0.5.14`); images with pictures.
11. **Long stories.** "Does the whole
    story get sent to the model? What
    happens as a story hits over 20000
    words?" No: each turn sends the
    story's last 24 lines
    (`ChatGPT.recap`) and the character,
    so cost stays flat but the narrator
    forgets what's older. Fix: a running
    summary plus the log (6), sent with
    every turn. Each turn now ends with
    the narrator's one-or-two-sentence
    summary of it. A request carries the
    opening, the last 6 turns in full,
    and the newest older summaries and
    journal entries that fit a shared
    budget of 16,000 characters. So a
    turn's cost grows with the story
    only up to that budget, then stays
    level; past it, the oldest
    summaries drop out and the journal
    is what's left of them. Turns
    played before this build have no
    summary: they're sent in full while
    they fit the 24 lines sent before.
    Status: done in PR 5l (`v0.5.11`).

## Earlier

- Build 9 (2026-12-19): held and
  equipped items, gold as an ordinary
  item (PR 5g); disputes settled without
  the player (PR 5h); new adventures
  from an idea (PR 5i); growth through a
  daily capacity, "more dynamic and
  distinct from DnD", documented only
  (roadmap, Growth).
