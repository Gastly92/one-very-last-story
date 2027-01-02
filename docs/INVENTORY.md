# Inventory and turn design

The inventory is a reason to play in the
app. The player should be able to tell
what changed, why it changed, and what is
left without reading the whole chat.

## Who owns what

- The narrator interprets intent, decides
  when checks matter, and tells the story.
  It can propose effects but can't write
  a save or supply a purported roll.
- The local game engine owns rolls and the
  inventory ledger. Use explicit actions
  such as use an item or add loot. Coins
  are items like any other (`gold`, or
  whatever a seller takes, from the
  story). Reject missing items,
  nonpositive quantities, and unsupported
  changes. Remove empty stacks. Apply the
  approved batch atomically.
- The character has no health number:
  the story names their layers
  (`Save.layers`), such as grit, a mail
  coat or a ward, each with how much is
  left. Harm is rolled by the app: a
  blow comes off the layer the Guardian
  says meets it, then the ones under it,
  and harm that lasts
  (`Save.conditions`) off the innermost
  first. The narrator can't take harm
  off itself. Mending fills the
  innermost first, unless the narrator
  names one.
  The narrator can add or grow a layer
  (`shield`) or take one away (`shed`,
  never the last), up to six. With
  nothing left in any, the judge says
  whether the character lives (see [More
  game](GAME.md)). The review (called
  the Keeper in the app) counts mending
  across all layers, not which one, and
  what ended a lasting harm. It doesn't
  report harm: the dice settle it.
- Followers and allies carry their own
  things (`Save.party`), under the same
  ledger rules: the narrator names whose
  item a change is (`who`), and handing
  something over uses it from one and
  adds it to the other in one batch.
  So does anyone else who matters
  (`Save.others`: foes, strangers, a
  crowd on one sheet). All of them have
  layers and skills too, made by the
  Keeper (`Casting`), and lose layers to
  the app's dice as the character does.
  The review reads only the character's
  own changes.
- What can't be seen on someone is kept
  apart from their items
  (`Companion.secrets`): not on screen,
  and not told to the narrator. A search
  (`Frisk`) is rolled by the app, moves
  what it finds among their items and
  says only that. Taking it is then a
  hand-over like any other. In the turn
  it's found, the app refuses anyone more
  of it than was taken from whoever had
  it (`Loot`).
- The spots of the place at hand
  (`World`, since 0.14.0) hold things on
  sheets of their own, hidden ones too:
  taking or leaving something moves it
  between a spot and a person, as between
  two people.
- What the character, or someone with
  them, leaves in a spot is theirs
  (`Stack.stored`, since 0.18.0). It
  keeps its note and weight, the
  character's screen lists it by place,
  the narrator is told of it wherever
  they are, and its place is never
  forgotten. With no spot that fits, a
  thing is left under the place's own
  name. A thing for a name that's
  neither someone nor a spot here is
  refused: until 0.17.0 it made them a
  companion, so a roof became one.
- What the Joker hides (since 0.15.0) is
  a hidden thing in a spot no one has gone
  through, like the Keeper's own: found by
  a search, and never money.
- A character who dies (`Save.lives`)
  leaves their things where they fell, on
  a sheet of their own in `Save.others`.
  The player may go on with someone
  else's sheet. A `revive` uses up what
  the way back takes, in one batch, only
  in time and only once, and the review
  must read it too.
- Pools and skills go through the same
  ledger (`Save.pools`, `Save.traits`):
  a `spend` the pool can't pay is
  refused, a `restore` stops at full,
  and `grow`, `learn`, `forget` and
  `rate` (a skill's number) are the
  narrator's awards. Others have
  skills too (`Companion.traits`), with
  no pools. The review
  doesn't read them, but for what a
  `restore` puts back, and when the
  judge keeps the review's reading they
  stay as the narrator staged them.
- Needs (`Save.needs`: hunger, sleep, a
  battery) wear down by the minutes the
  review reads in each turn, which move
  the story's clock too (`Save.elapse`).
  The narrator meets one with `restore`,
  from 1 to 20, and the review checks
  it by where that leaves the need. A
  low one lowers what the pools and
  skills it weighs on can do, and a
  critical one does harm. A pool that
  comes back with a need or by the clock
  (`Refill`) is refilled by the app.
- Items' details (`describe`: a note, a
  weight, what a container holds) and
  the carrying limit (`limit`) are the
  narrator's too. The load is counted,
  shown and sent with each request,
  but going over the limit isn't
  refused: the character is encumbered
  and the narrator plays it. A
  `describe` of something the
  character doesn't have is dropped.
- A new adventure's starting kit comes
  from the player's idea: ChatGPT lists
  everything the character carries,
  with counts and places (`begin`), and
  the app keeps it only if each item is
  named once with at least one of it.
  A second call then checks the kit is
  comprehensive, down to underwear, and
  lists what's missing (`complete`);
  the app only adds, and a failed or
  slow check leaves the kit as written.
  Counts in a kit run from 1 to 999,999,
  and the ledger refuses a sum too big
  to count.
- Where each item is comes from the
  story: in the pack by default, or held,
  worn, sheathed, balanced on a head.
  The narrator infers it and moves items
  (`move`), and takes up what the player
  uses from the scene. The review doesn't
  compare places, only what the
  character has, so a place never
  disputes a turn.
- A fresh model call reviews inventory
  effects. Start with a separate call to
  the same supported model. A different
  model may catch different mistakes,
  but it isn't a launch dependency.
  The reviewer has no tools or write access.
- If the narrator's one correction
  doesn't settle a turn, a third call,
  the judge, reads the turn and both
  readings and keeps one, so the player
  never has to act on a disagreement.
  The review's reading is used only if
  it keeps every roll's cost and the
  ledger takes it; otherwise the
  narrator's stands.

Unit tests can prove that a bad action
doesn't corrupt the ledger. They can't
prove the narrator remembered an action.
The reviewer looks for omissions as well
as incorrect proposed effects.

## One player message, multiple rolls

1. Load the local save and send a bounded
   recap and relevant state to the narrator.
   Give each pending turn a stable ID and
   record its starting save revision.
2. The narrator requests a roll when it
   matters. Record which action the roll
   resolves. For an action with a cost,
   validate and stage that cost before
   rolling, then bind it to the action.
   Persist the pending turn ID, action
   ID, expression, label and result in
   the local store before returning or
   showing the result. On persistence
   failure, reveal no result. A later
   roll may depend on an earlier one.
   No pre-rolling or invented results.
   One roll can hold a die for each of
   several people, saved together; each
   person's strength is found on their
   sheet before any die is rolled.
3. Validate and stage inventory, sheet,
   quest and log changes in the pending
   turn. Later tools can see staged
   state. A change the ledger refuses,
   or a call the tools can't read, is
   saved in the turn with why and told
   to the narrator, which corrects it
   (the words written with the refused
   step are dropped);
   past three in a turn, the turn
   stops. The last committed save stays
   unchanged. Show durable dice results
   and provisional narration, but only
   saved receipts show final changes.
4. Before finalizing, give the reviewer
   the player's message, relevant
   starting inventory, saved rolls with
   action labels, and draft scene text.
   Omit the narrator's reasoning and
   inventory tool calls, proposals and
   receipts, including staged roll costs.
   Labels name the action, not its cost.
   Ask what was actually spent, used,
   gained or lost, with item and quantity,
   supporting evidence and any ambiguity.
   Include a no-change outcome. Repeated
   prose doesn't make a repeated spend.
5. Compare normalized effects against
   the proposals. On agreement, check
   the starting revision again and commit
   approved inventory, sheet, quest and
   log changes with the final story in
   one transaction. Draw receipts and
   totals from that saved transaction.

For example: sneak behind a wall and
then try to shoot. If the guard stops you
before release, no arrow is spent. If you
release the arrow and the attack misses,
one arrow is spent. Request the attack
roll only after committing to releasing
the arrow and staging its cost. No second
roll if the first check ends the attempt
before the shot. Once a roll is recorded,
its action and committed cost are fixed;
reconciliation can't take them back.

## When they disagree

Keep the recorded rolls and make one
bounded reconciliation attempt. Identify
the mismatched effect with evidence. A
clear correction can restage the inventory
proposal or revise provisional prose, but
it must not change a settled roll or invent
a new outcome to justify the proposal.
Compare the corrected version again before
committing. Don't let either model silently
overwrite the ledger.

If evidence is ambiguous, clarify only
facts that cannot change a recorded
roll, its action or its cost. For
example, ask which pouch gets already
awarded loot, not whether an arrow already
fired was held back. Keep the previous
save visible while the turn is pending.

If review fails, allow retry or leaving
the campaign and resuming later. Allow
discard only before any roll has been
recorded; discard drops all staged
changes. After a roll, keep the pending
turn and resume it before accepting a
new turn in that campaign. Reuse the
saved roll for the same action after a
retry or restart. A new request ID
doesn't create another roll.

Show an explicit receipt, for example
"Arrow used · 5 left", only after commit.
Compare inventory effects, not story style
or whether the reviewer would have made
a different ruling.

## What to test

- Local tests: overspending, zero/negative
  quantities, using the last item,
  nonexistent items, duplicate effects,
  whole-batch rollback, stale revision,
  and restart before and after commit.
- Scripted turns: stealth fails before
  shooting; stealth succeeds and the
  shot misses; prose implies a spend but
  no tool called; duplicate or wrong item;
  an ambiguous turn; reviewer failure.
  Test a restart before and after showing
  a roll, a failed commit that changes
  neither HP nor items, and that discard
  cannot reset a recorded roll.
  Verify a weak or wrong review cannot
  create a balance the game rules forbid.
- During playtesting run the reviewer on
  every turn, including turns with no
  tool calls. That is how we find misses.
  Measure it in play, not by replaying
  turns (decided 2026-12-24): each saved
  turn keeps a marker of how its review
  went (disagreed, corrected, ruled by
  the judge, questions asked, steps
  refused, the wait for narration and
  for review), the journal sums them
  up, and the player flags a turn the
  story got wrong. Flags are the missed
  changes; corrections the player
  wouldn't have wanted are the false
  alarms. This doesn't compare no
  reviewer or a second model: replay a
  labeled, sanitized set of turns for
  that only if the markers leave it in
  doubt.
  Keep live campaign text out of the repo.
  Change when review runs only if the data
  shows we still catch silent omissions.

The additional call consumes time and
provider usage. A narrow, read-only review
with a short rubric is the first bet, not
a group of agents debating every turn.
