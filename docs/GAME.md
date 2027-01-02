# More game: the plan

The plan for the ideas in
[Roadmap](ROADMAP.md) ("More game"),
talked through one at a time with the
maintainer on 2026-12-28 and 29. Their
own words on each idea are in
[Feedback](FEEDBACK.md) (build 25).

Steps 1 (0.8.0), 2 (0.9.0), 3 (0.10.0),
4 (0.11.0), 5 (0.12.0), 6 (0.13.0), 7
(0.14.0), 8 (0.15.0) and 9 (0.16.0) are
built, not played yet; nothing else here
is.
"Decided" is agreed. What a section marks
as proposed is Claude's way of doing it,
open to change when its step is built or
played. The order of building is at the
end.

## Open decisions

A new one goes here before it's asked.

None right now.

## Decided

- [x] **G1. What moves a need: the
  review** (the maintainer,
  2026-12-28). The review says how
  much time the telling showed
  passing, "the same way the narrator
  is responsible for deciding roll
  difficulty", and the app works out
  the drain by a formula, as it rolls
  the dice. The narrator reports
  nothing. Turned down: the narrator
  reporting time every turn
  ("Sometimes 50 turns could play out
  in the span of an hour passing,
  during which hunger may not change
  much"), and counting turns. With it:
  - Nothing checks the review's
    reading of time: "it's not hyper
    critical".
  - A turn saved without a review
    isn't lost time: the next review
    reads where things stand since the
    last one that worked. Exactness
    isn't needed.
  - The drain depends on the
    character, and never goes "off the
    cliff": levels come down
    reasonably, whatever the span.
  - When weeks pass in one turn, the
    character is taken to have eaten
    and rested, and starts refreshed.
  - The narrator sees the levels. It
    says more as one nears critical,
    and otherwise nudges where the
    story offers the chance: a little
    hungry near a restaurant, late at
    night already at the inn.

- [x] **G5. The review says the time
  as one number: minutes** (the
  maintainer, 2026-12-28: "this one
  number to show minutes per turn,
  determined by the reviewer is
  great"). The minutes the telling
  showed passing, 0 for none, as the
  narrator gives a roll one number
  for its difficulty. Minutes, not
  hours, so short turns add up; not a
  span from a list. The app keeps the
  time since the character last ate
  and last slept, adds the number to
  both, and reads each need's stage
  from it.

- [x] **G2. The player sees a word**
  (the maintainer, 2026-12-28: "a word
  is best, because it depends on the
  context of the story. Like inventory
  item descriptions, it needs to be
  dynamic"). On the character screen
  only; no number. The word is the
  story's, not a fixed "Hungry".

- [x] **Restoring a need: the
  narrator says it, the review checks
  it** (the maintainer, 2026-12-28:
  "the narrator would do it and the
  reviewer would review"), as with
  every other change to the character
  today. How much depends on what was
  eaten: "a scrap of bread ... might
  have little impact. But eating a
  whole meal could leave you full."
  The form of "how much" is G6.

- [x] **G6. How much is restored: one
  number from 1 to 20** (the
  maintainer, 2026-12-28: "1 to 20 is
  flavorful"). How far a meal or a
  sleep meets the need: 1 a crumb, 5 a
  scrap of bread or a doze, 20 a whole
  meal or a full night. Each point is
  a twentieth of the need. The scale
  is the d20's, which the narrator
  already uses for difficulty. Turned
  down: 1 to 10, sizes from a list,
  minutes. Proposed with it: the
  review's reading is compared by
  where each leaves the need (the same
  stage is a match), not number for
  number.

- [x] **G4. Heat and cold aren't
  needs: they're harm, like anything
  sudden** (the maintainer,
  2026-12-29): "Hunger and rest occur
  over time, while heat and cold can
  be sudden", and so can "fall damage,
  heavy hail, rock slide, all sorts of
  events". "Let's keep it dynamic." So
  no heat meter and no heat number
  from the review. This replaces a
  scale from 0 (absolute zero) to 20
  (lava) agreed the day before, and
  with it G7 (how clothes count in
  that number), which was never
  settled and is no longer needed.

- [x] **G8. Layers stay, and say what
  they stop** (the maintainer,
  2026-12-29; reverses the leaning to
  drop them). Each layer meets some
  harm and not other: a rock creature
  immune to lava, a rubber suit to
  shock, heavy armor resisting a
  slash, clothes that keep you warm
  but do little against an arrow.
  Novarena keeps this in tables of
  damage types and resistances; "here
  it's dynamic", so no tables.
- [x] **G10. Damage and defense are
  rolled** (the maintainer,
  2026-12-29). The narrator picks the
  size of the damage die (d4, d6, d10
  and so on), as it sets a roll's
  difficulty, and nothing checks it.
  The review decides how the character
  defends, with its own die. The app
  rolls both. "That sets up an
  interesting dynamic between them."
  Replaces the narrator giving harm as
  a number from 1 to 20.

- [x] **G11. What the player does
  counts, by its creativity and not
  its length** (the maintainer,
  2026-12-29: "that's the creativity
  being rewarded I was wanting. But
  not just the verbosity, actual
  creativity"). Judged by the narrator
  (G20).
- [x] **G12. Layers get no note** (the
  maintainer, 2026-12-29: "I don't
  think layers need more description.
  Let the reviewer assess that"). The
  review judges what a layer stops
  from its name and the story.

- [x] **G9. A turn with harm ends on
  the blow** (the maintainer,
  2026-12-29: "that might actually
  work"). The narrator tells it up to
  the moment it lands and gives the
  damage die with `finish`; the review
  gives the defense in the one call it
  makes anyway, beside the minutes;
  the app rolls both. Turned down:
  asking the review mid-turn ("an
  extra call for every bit of harm is
  too much").
- [x] **G14. A fight goes in exchanges,
  not turns** (the maintainer,
  2026-12-29). Everyone acts at once
  in small steps, "your companions and
  foes all making decisions for
  themselves in the moment". One
  exchange stands for a whole round,
  isn't held to six seconds, and still
  rewards creativity. The narrator and
  the review each read it for
  themselves, the app rolls, and the
  judge has the last word when they
  can't agree. Why: going one by one
  through a larger battle "would be
  exhausting to narrate".

- [x] **G15. One roll call can settle
  several people at once, each with
  their own bonus** (the maintainer,
  2026-12-29). Four people jump a
  crevasse: four dice, each compared
  for itself, so one can trip while
  the rest land. "Some units should be
  able to easily make a jump, while
  others struggle." The MCP server's
  `roll` is the model (`src/dice.ts`):
  several dice in one call, each
  result listed, with a modifier; it
  takes one label a call, so whose die
  is whose was left to the narrator.
  In the app each die carries a name.

- [x] **G16. Bonuses come from a few
  strengths each, which rise and fall**
  (the maintainer, 2026-12-29). The
  app keeps a few for the character
  and each companion, in the story's
  words with a number ("Nimble +4",
  "Heavy -2"); the narrator names the
  one a roll uses and the app adds it.
  Turned down: D&D's six traits,
  classes and races, and levels, "very
  limiting": they only ever rise, and
  past level 12 "make your characters
  have superhero powers". Here "a
  character might be strong in a skill
  at one point, but years later, have
  lost the art": ebb and flow.

- [x] **G13. Companions and foes have
  full sheets** (the maintainer,
  2026-12-29: not "much extra to
  track"). Layers, dice, strengths and
  a full inventory each, kept by the
  app. So a pickpocket's try or a
  search of a body has a settled
  answer.
- [x] **G19. The app keeps what the
  player hasn't found** (the
  maintainer, 2026-12-29). It's stored
  and not shown: one guard in the room
  has the key, and the player may try
  the wrong one. A place has its own
  things and layers too, most hidden
  until the player pokes around, asks,
  uses a tool, solves a puzzle or asks
  the right question, "as determined
  by the narrator and reviewer".

- [x] **G21. The review and the judge
  catch contradictions about a place**
  (the maintainer, 2026-12-29), as
  they do for the character: the
  review sees the whole sheet, hidden
  things included, and a telling that
  doesn't fit goes the usual way.
- [x] **G22. Crowds share a sheet**
  (the maintainer, 2026-12-29). Later,
  maybe: a setting that makes a full
  sheet for everyone, for immersion,
  with a warning that it takes time.
  Not in the first version.

- [x] **G17. A fourth role makes the
  world** (the maintainer,
  2026-12-29): its lore, its places,
  and their inventories and layers,
  hidden things included. The app
  stores them. Turned down: the
  narrator making them.
- [x] **G18. The narrator doesn't know
  what's hidden** (the maintainer,
  2026-12-29). It turns what the
  player says into movement in the
  world, "but doesn't know what's
  there either". Why: in the MCP
  games the one narrator "was often
  very forgiving": the guard checked
  was the right one, the lockbox in
  the middle of the room had the map.

- [x] **G28. The fourth role is the
  Keeper** (the maintainer,
  2026-12-29).
- [x] **G30. Quests the player chooses
  to take on, kept in the journal**
  (the maintainer, 2026-12-29): "much
  like inventory, keeping a quest log
  could be fun. It gives the game some
  direction." With one or more active,
  the narrator nudges toward them.
  With none, it's peace: resting,
  time with companions. Why: each turn
  the narrator nudges toward "some
  event", "but I don't think it knows
  what that is". It doesn't: its rules
  say nothing of a goal.
- [x] **G32. Word games with companions
  in times of peace** (the maintainer,
  2026-12-29: "we could add"). An
  idea to design later, after quests:
  see G48.

- [x] **G31. The Keeper makes the
  quests, and every one is optional**
  (the maintainer, 2026-12-29). No
  main quest. A rumor at the tavern
  leads to a bandit lair, where stolen
  goods will be sold at some time; if
  it's tonight, "you can't just walk
  there". The world goes on without
  the player: against a great evil
  they "can let some other heroes deal
  with it and hear about it later,
  maybe even meet those heroes", or
  "take care of things themselves. Up
  to the player." Turned down: the
  narrator making them up as it goes.

- [x] **G29. The app's role is the
  Scribe** (the maintainer,
  2026-12-29: "the scribe is in charge
  of sums, including minutes passed").
  It stores everything, rolls the dice
  and adds up. The Journal is what it
  writes for the player: what the
  character knows, never a secret.
- [x] **G33. A quest can find the
  player** (the maintainer,
  2026-12-29). They may end up in the
  middle of one by chance, "without
  anyone but the keeper knowing about
  it": shopping at the market with
  companions when bandits raid it.
  Stay and help or run, "up to them".

- [x] **G20. The narrator alone judges
  how a player plays, and it moves
  every roll** (the maintainer,
  2026-12-29). It "should like players
  that move creatively and
  professionally, rather than boring
  or clumsy or careless". By the idea,
  not its length (G11). This replaces
  both the narrator and the review
  judging it, agreed a moment before:
  the review sees a turn only once
  it's told, so a dispute over a roll
  would mean telling it again (G34,
  dropped with it).
- [x] **G3. What a low need costs
  depends on the character** (the
  maintainer, 2026-12-29). The story,
  naming a need, says what it weighs
  on: how much a pool can hold (hunger
  on a knight's stamina) or some
  strengths (no sleep on a thief's
  steady hands). Left critical, it
  deals harm and can kill. Turned
  down: the same cost for everyone,
  and the narrator deciding each time.
  Proposed amounts: low, a pool holds
  a quarter less or a strength loses
  2; critical, half less or 5; back at
  once when the need is met.

- [x] **G23. Each skill comes back in
  its own way** (the maintainer,
  2026-12-29). Sleep is "character
  dependent, and so should skills
  replenishing": some need a stop at a
  place, some a night's rest, others
  "when the sun rises next". Turned
  down: sleep refilling every pool.

- [x] **G24. Harm that lasts wears at
  the inner layers** (the maintainer,
  2026-12-29). Freezing "will whittle
  away at your inner layers until you
  get to shelter, warmth"; poison does
  the same, "if you are not immune to
  it, until you find a way to
  recover". The app keeps it, in the
  story's words.
- [x] **G35. The last role: the Joker**
  (the maintainer, 2026-12-29). "No
  role currently balances against the
  keeper." It "invites chaos into the
  keepers world" and "wants the player
  to have fun": "a mix between a
  poltergeist" and something that
  jumps into nearby minds and objects
  to sway them. If the Keeper's answer
  is "far away or unreasonable" (the
  antidote in the alchemist's hut), it
  can put one closer by: a statue that
  falls as they walk in, a faint
  flicker of light to the northwest.

- [x] **G39. The reviewer bargains with
  the Joker, as the narrator consults
  the Keeper** (the maintainer,
  2026-12-29). Two pairs: the narrator
  asks what's in the world; the
  reviewer, who looks out for the
  player, asks the Joker to bend it.

- [x] **G38. The reviewer is now the
  Guardian** (the maintainer,
  2026-12-29).
- [x] **G41. The Keeper checks what
  changed, not the Guardian** (the
  maintainer, 2026-12-29). The review
  of the inventory is between the
  narrator and the Keeper, who
  "doesn't care about the player" and
  "just cares that every person and
  thing is accounted for and in the
  right spot". So the Guardian is free
  to take the player's side. The judge
  settles the narrator against the
  Keeper. It follows (proposed) that
  the Keeper also checks meals, sleep,
  refills, finds and quests done.

- [x] **G40. The Keeper ends every
  turn and keeps the time; the
  Guardian is asked when it matters**
  (the maintainer, 2026-12-29: "the
  keeper keeping time makes more
  sense"). The Keeper checks what
  changed and gives the minutes, in
  the one request a turn ends with
  today. The Guardian is asked beside
  it only when the player is hurt or
  in trouble, which the Scribe tells:
  a blow, a condition, a critical
  need, a time running out, many turns
  with nothing found. This moves the
  minutes from the review (G1, G5).
- [x] **G36. The Joker gets up to
  things while the player types** (the
  maintainer, 2026-12-29), in the
  background and unasked, besides its
  bargains.

- [x] **G26. Every place has exits, and
  the Keeper lays foundations beyond
  them in the background** (the
  maintainer, 2026-12-29). Places
  never used are kept in the
  "backrooms": when the game needs a
  place, the Keeper can bring one out
  "instead of being asked to generate
  something new again". Turned down:
  making a place at the door.

- [x] **G27. The narrator fills in what
  the Keeper didn't make** (the
  maintainer, 2026-12-29): "they can
  invent the in between, as they wrote
  the story with the player". Turned
  down: "nothing of note" every time.
- [x] **G37. Once seen, it's true** (the
  maintainer, 2026-12-29). "The joker
  acts on the unknown, it doesn't
  modify the known. Like a quantum
  situation, once observed, truth
  becomes immutable." Its other limits
  stand: the player still has to act
  on its signs, and it can't heal,
  hand over or kill.

- [x] **G25. A good enough plan ends a
  fight outright** (the maintainer,
  2026-12-29): "this goes back to
  rewarding creativity and imagination,
  rather than the mechanics of a turn
  based battle system, which this game
  is moving away from". When the plan
  has left a foe no defense (unseen,
  unhurried, sure the room is clear),
  the narrator ends it and the Keeper
  agrees, or the judge settles it.
  Layers needn't be worn down first.
  It can happen to the character too,
  after a warning. Turned down: every
  fight going through the layers.

- [x] **G42. A death can be undone, if
  the story has a way** (the
  maintainer, 2026-12-29). For a recent
  one, "if certain components are
  gathered or certain story dependent
  requirements are met": a spell, "a
  journey to the underworld", "a
  repair shop for an android".
- [x] **G43. After a death that can't be
  undone, the player may go on as
  someone else** (the maintainer,
  2026-12-29), "rather than game over":
  as an ally, who can finish the last
  fight and honor the fallen; or as "a
  villain in their story", from that
  point; "or just have their story
  end". "These cases would be rare".

- [x] **G44. The judge decides whether a
  death is final** (the maintainer,
  2026-12-29): "like the grim reaper",
  and death is "a rare occurrence".
  "The guardian can plead their case,
  but the judge makes the final
  decision." No pleading saves a jump
  from 20 stories for no reason,
  though the Joker "could perhaps
  bring in a gust of wind", or not. A
  lethal blow is different: there the
  Guardian can plead for their life.
  Turned down: the Keeper deciding by
  rules set at the story's start.

- [x] **G45. An unusable Guardian answer
  drops the blow** (the maintainer,
  2026-12-29). It's asked twice, then
  the blow is dropped and the turn
  saved, with a note in "How turns
  went" and to the narrator. With no
  answer at all, the turn is still kept
  to be tried again. Built in step 2
  (0.9.0).
- [x] **G46. The dark bargain** (the
  maintainer, 2026-12-29). The player
  may take over a villain or any other
  NPC (G43). Separately, the Joker may
  sway the judge with a tempting offer:
  the hero comes back at a dark price,
  as a paladin who forsakes their oath
  and swears one to an evil power. For
  step 5, which settles how it fits
  with the Keeper naming ways back and
  the Joker not bringing anyone back
  (G37). How it fits, settled while
  building step 5: "The dark bargain" in
  "Death and after".

- [x] **G47. Every step is built before
  any is played** (the maintainer,
  2026-12-31): "build all these steps
  before playing and then test all at
  once", going on "one by one". So one
  pull request a step still, the next
  after the last is merged, and no
  TestFlight build until the last one,
  when the maintainer asks for it. This
  replaces playing each step before the
  next.

- [x] **G48. What a game earns comes from
  the story** (the maintainer,
  2027-01-01): "Stronger bond with
  friends. Gold from the inn keeper. Cast
  lots with strangers. It should be
  dynamic and based on the story". So it
  depends on who plays and what fits
  there, with no fixed reward, and games
  aren't for companions only. Turned
  down: Claude's "never things, money or
  skills".

## Who does what

Agreed (G17, G18, G35, G39 to G41), in
the maintainer's terms. In a decision
above, "the review" is who did the job
then: checking what changed, and the
minutes, are now the Keeper's; defense
and bargains are the Guardian's.

- **Narrator**: drives the story, sets
  difficulties, and keeps things
  moving; "sort of the angel/devil" on
  the character's shoulder.
- **Guardian** (the reviewer until
  G38): looks out for the player:
  gives their defense, and bargains
  with the Joker.
- **Keeper**: makes the world,
  its places and who and what is in
  them, hidden things included, and
  checks that each turn accounts for
  every one of them (G41), the time
  passed included (G40).
- **Joker** (G35): bends the Keeper's
  world so the player has fun: a sign,
  a mishap, an odd idea in someone's
  head. It sees the Keeper's sheets
  and the player's trouble.
- **Judge**: settles disputes between
  the others, and decides whether a
  death is final (G44).
- **Scribe** (the app itself, not a
  model): stores everything, rolls,
  and does the sums, the minutes
  passed among them.

What each wants, as the maintainer put
it (2026-12-29): the narrator, the story
to keep going; the Guardian, the player
alive; the Joker, fun; the Keeper,
things tidy and accounted for. The
Scribe just writes it all down, and the
player plays the game.

Who is asked, and when (proposed, from
G36 and G40). Dot's concern, passed on
by the maintainer on 2026-12-29, is
waiting and too much meddling: so the
narrator and the Keeper are the everyday
pair, and the others come only when
their part matters.

```
Turn              Asked, in order
quiet             narrator, Keeper
hurt, in trouble  narrator, Keeper with
                  Guardian beside it
disputed          and the narrator to
                  correct, the Keeper
                  again, then the judge
may be fatal      and the judge, then
                  the narrator to tell it
behind the turn   Joker (rarely), Keeper
                  (new places)
```

- **Side by side costs the longer wait**,
  not both. Only a dispute or a death
  adds waits one after another.
- **The Joker isn't a rescuer.** It
  makes the world more interesting,
  and doesn't quietly undo bad
  choices: help is rare, has a price
  and can be missed.
- **Each role's wait is kept** with the
  turn, as the narrator's and the
  review's are today, so a slow one
  shows.

Proposed for the Keeper:

- **It makes the world before the
  player acts**, and isn't told then
  what they're trying to do or hoping
  to find, so it can't be kind or
  cruel about it.
- **It's told the story so far**, the
  journal and the places made, so the
  world holds together.
- **Anything the story can't go on
  without** can be reached at least
  two ways, so one missed key never
  ends it.
- **Making and checking are two
  requests**: it makes only when a new
  place or person is needed (G26), and
  checks each turn (G40), so what the
  player just tried doesn't shape what
  it makes.

Proposed for the bargain:

- **The Guardian asks** when the player
  is wasting away, short of time or
  getting nowhere: what's wrong, and
  what would be fair.
- **The Joker answers once**, with the
  help and its price: the light in the
  storm is real, and it's a wolf
  hunter's camp. It may refuse. No
  haggling back and forth, as each
  round would be a request.
- **The Scribe writes it into the
  world**, within the limits (G37),
  and tells the narrator only what the
  character would notice.
- **It runs behind the turn**, while
  the player reads, and is felt on the
  next one.

Proposed for work in the background
(the Joker's, and the Keeper's new
places):

- **It starts when a turn is saved**,
  while the player reads and types.
- **The turn never waits for the
  Joker**: if the player sends first,
  what it did counts from the turn
  after. Only the Keeper is waited
  for: a place walked into, or one
  searched before it's finished (G26).
- **It lands between turns only**, so
  the world never changes halfway
  through one.
- **The Scribe checks it on landing**,
  against the story as it is by then:
  the same story, not reopened or
  taken back since, the same place,
  and nothing the player has seen or
  been told in the meantime, a spot
  they found empty included. What
  doesn't fit is dropped. So "once
  seen, it's true" (G37) is kept by
  the app and its tests, not left to
  the models.
- **Not after every turn**: a hidden
  roll by the Scribe says when the
  Joker stirs, more often when things
  are quiet or stuck. It costs no
  wait, but each time is a request of
  the player's ChatGPT allowance.
- Only while the app is open.

Chosen while building the Joker (0.15.0),
open to change:

- **It does one thing at a time**: an
  event the character can notice, an idea
  in the head of someone there, a new way
  on, a thing hidden in a spot no one has
  gone through, or nothing. The narrator
  hears of it on the next turn, and may
  leave it out if it can't fit.
- **The hidden d20**: after a turn it
  stirs on 1 or 2, or on up to 5 in
  trouble or when the last three turns had
  no dice. Then it rests three turns,
  whatever it did.
- **Trouble**, as the Scribe tells it: a
  quarter or less left in the layers, a
  harm that lasts, a critical need, a way
  back with a quarter of its time left,
  a quest whose time they know with a
  quarter of it left (since 0.16.0), or
  five turns with nothing gained. Then
  the Guardian asks first, in a request
  of its own, and the Joker answers it or
  refuses.
- **Help has a price**, or the app won't
  take it. What's really behind a new way
  on, its catch included, goes to the
  Keeper alone, who makes the place by
  it. A hidden thing's catch is on the
  thing, for whoever finds it.
- **What the app refuses**: what names a
  hidden thing or an untold place (a
  hidden thing's own sign and catch
  included), a spot
  already gone through, money, a thing
  that's there already, a way on that's
  there already, and an idea in the
  player's character or someone gone. It
  asks once more, then lets it be. Whether
  an event fits what was told is left to
  the models.
- **If the player sends first**, what it
  did waits for the turn after, and is
  dropped if the character has moved on
  or is someone else by then.
- **The gust comes after the dice**, not
  beside the Guardian: only once a blow
  has left nothing, on 10 or less of a
  hidden d20, and never twice in a turn.
  So no other turn pays for it, and the
  Joker knows by then whether the Keeper
  named a way back. It adds a wait to
  that one turn, and the turn goes on
  without it if it can't be reached.
- **The dark bargain** is offered in the
  same answer. It's the Keeper's way, with
  the same things or fewer, the same time
  or more, and another price; the app
  doesn't take anything harder. What it
  weakens, it weakens twice as much. The
  judge may allow it in place of the
  Keeper's own, and the player then sees
  its terms and chooses.
- **After the fact**, "How turns went"
  says that the Joker had a hand in a
  turn, never in what. A thing it hid
  isn't mentioned.

## Needs: hunger and rest

Agreed: G1 to G3, G5, G6, G40. Built in
0.10.0 as proposed, to be confirmed by
playing (what was chosen while building
is at the end):

- **What a need is.** A pool marked as
  a need. The story's opening names
  them for the character, as it names
  pools, with how long each lasts: an
  android has a battery, an elf may
  have no sleep, a giant eats more
  often. No fixed list.
- **Stages.** Fine, low, critical, by
  how full the need is. The narrator
  is told each need's stage (not a
  number) with the character.
- **What the Keeper reports**, with
  the changes it checks: the minutes
  the telling showed passing (G5),
  and any eating or sleep it read, to
  check the narrator's.
- **The formula** (the Scribe's, like
  the dice; no model decides it, and
  no chance is in it). A need's stage
  comes from the time since it was
  last met, against how long it lasts
  for this character. One turn takes
  a need down one stage at most, so
  nothing falls from fine to critical
  unseen. Past some days in one turn
  the character is taken to have
  eaten and rested as they went;
  weeks or more, every need starts
  met.
- **Restoring.** The narrator stages
  it with how much (G6), in the call
  it makes today: `change` with a
  `restore` effect, which already
  takes a pool's name and an `amount`.
  The `use` of the food goes in the
  same call. A mismatch with the
  Keeper's reading goes the way of any
  other: the narrator's correction,
  then the judge. The small line a
  change leaves in the story shows a
  need's word (G2), never a number.
- **The word shown** (G2). Proposed
  reading of "dynamic": the story
  writes the words, as it writes an
  item's note. Naming a need, it gives
  a word for each stage that fits the
  character (a battery: "Charged",
  "Running low", "Nearly drained"),
  and the narrator may reword them as
  the story goes. The Scribe picks the
  word by stage, so what's shown
  always matches the formula.
- **Nothing new on the story screen.**

Chosen while building, open to change:

- **A need is its own thing**, not a
  pool: the most a character has is
  four. `restore` meets it by its name.
- **How long it lasts** is one number,
  the minutes until it's low (480 for
  hunger, 960 for sleep, as the writer
  is told); critical comes at three
  times that. Each point of G6 is a
  twentieth of that whole time, a bit
  over an hour for hunger.
- **Time passes before anything is
  met**, so a night's sleep ends
  rested, though it took eight hours.
- **Long turns**: past two days in one
  turn they saw to it as they went, and
  past a week every need starts met. A
  need that lasts longer than that
  still wears down.
- **What a low need weighs on** shows on
  the character screen ("Peckish: −2 for
  now"). Two needs on the same thing
  don't add up: the heavier counts.
- **Left critical**, it's rolled like
  lasting harm: a d4 each time it lasts
  again (every 8 hours for hunger), off
  the innermost layer first, with the
  Guardian asked beside the Keeper. One
  that turns critical this turn does
  nothing until the next.
- **The clock** starts at the opening's
  time of day. The narrator and the
  Keeper see it; the player doesn't.
- **A turn no review could read** is
  told to the next one, which counts its
  time too.
- **`need`** lets the narrator reword a
  need, change how long it lasts, or
  start one the story gives (a curse's
  thirst). It can't take one away yet.

## Rolls for several at once

Agreed: G15. Built in 0.8.0 as proposed,
to be confirmed by playing:

- `roll` takes a list (`tries`): who,
  what's attempted, and which strength
  it leans on (G16), against one
  difficulty for the thing itself. The
  Scribe rolls a d20 for each and adds
  the bonus.
- The story shows a line for each, with
  its sum: "Mira · Leap the gap: rolled
  9 + 4 (Nimble) = 13, needed 12:
  success".
- **The narrator's view of the play**
  (G20) goes with the roll, from -5 to
  5, and is added to every die of the
  turn, companions' too. The turn's
  first one holds, so it's always given
  before a die is seen. The line shows
  it ("+ 2 (your play)").
- A strength that isn't on that
  person's sheet is refused before any
  die is rolled, and the narrator told,
  so no one rolls without a bonus they
  were due. Since 0.11.0 a stranger or
  a foe leans on their own sheet's;
  with no sheet yet, they roll with
  none.
- One person rolls once in a list; a
  crowd rolls once, as one.
- It's one step of the turn however
  many roll, so it adds no request.

Since 0.9.0 a failed roll may end the
turn on a blow (G9), and since 0.11.0
for anyone who tried.

## Strengths

Agreed: G16. Built in 0.8.0 as proposed,
and what years do in 0.10.0, to be
confirmed by playing:

- **They are the skills the character
  has today**, with a number added.
  Everyone else with a sheet gets the
  same short list, up to six each, with
  no pools. The character screen shows
  the character's and their companions'.
- **`rate` sets a number** and nothing
  else does by accident: a skill
  learned again without one keeps it.
- **The number runs from -5 to +10**:
  +2 trained, +5 expert, +10 a legend,
  below 0 a weakness. With a ceiling,
  no one outgrows the dice.
- **Up**: rarely, when the story earns
  it (practice, a teacher, a hard
  lesson), a point or two at a time.
- **Down**: an injury, age, a curse, or
  years without use. When the Keeper's
  minutes say a season (90 days) or more
  went by in a turn, the Scribe asks the
  narrator,
  with the next turn, to look at the
  strengths again: some fade, others
  grew with what filled those years.
- **Back again**: a lost art returns
  faster than it was first learned,
  as the strength stays listed, low,
  and its note says what it was.
- **Every change shows** as a line in
  the story ("Swordplay +7 to +3"),
  so none is a surprise.

## How skills come back

Agreed: G23. Built in 0.10.0 as proposed,
but for places that refill, which come
with the Keeper's places (step 7). To be
confirmed by playing:

- **Each pool says how it refills**,
  in the story's words, written with
  the pool ("at a shrine to the Moon",
  "with sleep", "at sunrise"), and the
  character screen shows it. A skill used
  once a day draws on a pool of one.
- **With rest**: by the share the
  sleep met (G6, 1 to 20), so a doze
  gives a little. A character who
  doesn't sleep has another way.
- **By the clock**: the Scribe refills
  it when the time comes (sunrise, the
  full moon, a week). The opening says
  what time the story starts at.
- **At a place, or by doing
  something**: the narrator says so
  when it happens and the Keeper
  checks it, as with a meal. It'll put
  such places in the world too (step
  7).
- **Nothing else refills it**, unless
  the story gives a reason the Keeper
  agrees with (a potion, a gift). A
  refill it didn't read goes the way of
  any other mismatch: the narrator's
  correction, then the judge. They
  match on whether a pool came back,
  not by how much. A potion on top of
  a night's sleep counts only if the
  Keeper read it too, or the judge
  keeps it.
- **With rest** means with any need: a
  pool can come back with an android's
  charge as with sleep. Each refill the
  Scribe makes shows as a line in the
  story ("Mana +4").

## Harm and layers

Agreed: anything that happens to the
character can hurt them, with no fixed
list and no meter for any one cause
(G4); layers stay (G8), with no note
(G12); damage and defense are both
rolled (G10); a creative defense earns
more (G11).

Built in 0.9.0 as proposed, to be
confirmed by playing (what was chosen
while building is at the end):

- **The narrator calls for damage**
  with what's coming in a few words
  ("an arrow from the dark") and a
  die, as it ends the turn (G9).
- **The Guardian answers** with the
  layer that meets it and one of: a
  defense die; nothing (it goes through,
  as an arrow through a coat, to the
  next layer in); or immune (no harm).
  It goes by the layers' names and
  what's worn or held.
- **Danger shows before it lands**, a
  turn ahead where the character could
  see it coming (the guard draws a
  sword), so the player's next words
  are the defense. A true surprise
  lands at once, against what they
  were doing: caution pays.
- **The narrator's view of the play**
  is one number, from -5 to 5, given
  before any die is rolled and added
  to the turn's rolls and to the
  character's defense. 0 is a plain
  "I dodge"; above it, an idea that
  would work here: using the place,
  something carried, a skill or a
  weakness in a way that fits. One
  short sentence can earn 5. Below 0:
  careless or clumsy. Earns nothing:
  length, fine words, saying it works,
  things the character doesn't have.
  The same trick again earns less.
- **The Guardian's die** goes by
  layers and gear, not creativity.
- **The Scribe rolls both** and takes the
  defense from the damage. What's left
  comes off that layer, and past it to
  the next one in, as harm does today.
  Never below no harm.
- **Neither can lean on the other**:
  each picks its die before any roll.
- The Keeper doesn't report harm rolled
  this way: it's settled already.
- **At nothing left in any layer** the
  judge rules on the character's life
  ("Death and after"). Beaten or
  captured, where the story has a way
  on, is as today.
- **Harm that lasts** (G24) is a
  condition: its name in the story's
  words, a damage die, how often it's
  rolled in minutes (a blizzard every
  few, a slow poison every hour), and
  what would end it. The Scribe rolls
  it by the clock, past the outer
  layers to the innermost. A layer
  immune to it stops it from starting.
  A warning comes first ("your fingers
  go numb"). The narrator says when it
  ends, and the Keeper checks.

Chosen while building, open to change:

- **Harm is no one's change any more.**
  The narrator can't take it off the
  sheet (`hurt` is refused): it ends the
  turn on a `blow`, or starts something
  that lasts (`afflict`). It still
  mends, and the Keeper still checks
  that.
- **The dice** are d4, d6, d8, d10, d12
  and d20; any other size is brought to
  the nearest one below.
- **The Guardian isn't told the damage
  die**, so its own can't lean on it.
- **A blow that goes through** meets
  the next layer in with no defense
  die, but the narrator's view of the
  play still counts. A broken layer
  can't meet anything.
- **Lasting harm wears before the blow
  lands**, the innermost layer first
  and then outward. It's rolled at most
  three times a turn, however long the
  turn took, so nobody wastes away in a
  night the player only heard about.
  One that starts this turn isn't
  rolled until the next. Six at most.
- **A Guardian that can't be read**
  (G45) drops all of the turn's harm,
  what lasts included, and nothing new
  that lasts starts. An answer that
  names a layer that's missing or
  broken, or lasting harm that isn't
  there, can't be read.
- **The Guardian's answer holds only
  for what the character has.** If the
  narrator's correction or the judge
  changes their layers, things or
  lasting harm, it's asked again before
  any die is rolled.
- **The last layer can't be lost**, only
  broken, so harm always has something
  to meet and someone spared always has
  one left.
- **A blow that's told can't be thrown
  away**: like a turn with dice in it,
  it can be tried again, not dropped.
- **The dice are rolled once.** They're
  saved before the judge is asked, so
  closing the app changes nothing.

Since 0.11.0 companions and foes have
layers too, and a turn can end on a blow
for each of them ("Combat without
turns"). Harm that lasts is the
character's only.

## Death and after

Agreed: G42 to G44. Built in 0.9.0: the
blow, the plea, the judge's ruling
(spared or final) and "no ruling, no
death". Spared leaves one in the
innermost layer and harm that lasts,
rolled no more than once an hour. Final
ends the story there. Built in 0.12.0:
ways back and going on as someone else, as
proposed, to be confirmed by playing (what
was chosen while building is at the end).
The Joker's gust and the dark bargain:
0.15.0, as "Chosen while building the
Joker" says.

- **What comes before the judge**: a
  blow that leaves nothing in any
  layer, or something no die fits,
  which the narrator calls deadly (a
  jump from 20 stories). Dice don't
  let anyone walk away from that.
- **The Guardian's plea comes with the
  defense**, in the same request, in
  case the blow is fatal: why they
  should live. No request of its own.
- **The Joker** may be there too, when
  the Scribe's hidden roll says so,
  asked beside the Guardian: a gust of
  wind, or nothing.
- **A way back is the Keeper's to
  name.** When a blow could be fatal,
  its check of the turn, in the same
  request, also says whether this
  world has one that fits what's known:
  what it takes, and how long there is.
  Or none.
- **The judge rules once**, on what the
  player did, what they were warned
  of, the plea and the gust, if any:
  - *Spared*: alive, barely, with harm
    that lasts (G24).
  - *Dead, but not beyond reach*:
    only if the Keeper named a way
    back. The judge allows it or not;
    it can't make one up or change its
    terms.
  - *Final.*
- **What it goes by**: death is rare,
  and earned. A reckless act with no
  reason weighs against, pleading or
  not; bad luck in a brave fight
  weighs for. It never changes a roll.
- **No ruling, no death**: if its
  answer is missing or can't be used,
  the turn is kept to try again.
- **Then the narrator tells it**, and
  if the character is dead the story
  screen offers what's open, and waits
  for the player:
  - *Find a way back*, if the judge
    allowed one.
  - *Go on as* someone: companions
    first, then others the story knows
    well, the one who did it included.
  - *End the story here*.
- **A way back is played, not
  given.** Either the player goes on
  as a companion who gathers what it
  takes, or as the fallen, where the
  way leads through the underworld.
  The Scribe saves its terms with the
  death, and keeps how long is left by
  the clock. When it runs out, the
  death stands.
- **The Scribe brings them back**, not
  a telling of it: only once what it
  takes is there and there's still
  time, using those things up in the
  same save, and only once, however
  often the story is closed and opened
  or the turn tried again.
- **It costs something**: what's used
  up, and a mark the story words (a
  weaker strength, a layer that never
  quite heals).
- **Going on as someone** hands the
  player that sheet, with its own
  layers, strengths, things and bonds
  (G13). Nothing is made up for it.
  What that person knew becomes the
  player's to know, and nothing else
  hidden is shown (G18). The story and
  its Journal carry on.
- **The fallen stay in the story**: in
  the Journal, with how they died, and
  their things where they fell.
- **The Joker can't bring anyone back**
  (G37), though it can put the way
  closer. Its gust comes before the
  ruling, while how it ends isn't
  known yet.
- It adds no request to a turn where
  nobody dies.

**The dark bargain** (G46), settled in
step 5, proposed until played. It's a way
back like any other: the Keeper names it,
the judge allows it, the player chooses
it, seeing what it leaves. So:

- The Joker never makes a way back or
  brings anyone back (G37). In step 8 it
  may only darken one the Keeper named:
  easier or nearer, at a worse price for
  good (an oath sworn to an evil power).
  That is its offer to sway the judge.
- With no way named, there's no bargain.
- Until step 8 there's no Joker, but the
  Keeper is told a price may be dark
  where the world is.

Chosen while building (0.12.0):

- **When the Keeper is asked**: only when
  the blow's worst roll could take what's
  left, or something wears at the
  character. It isn't told whether they
  died. One way back is open at a time.
- **What a way back says**: what must be
  done, up to four things it uses up,
  how long there is (an hour to a year),
  who does it (someone who was with them,
  or the fallen), what it leaves, and
  which skill or layer it weakens.
- **Bringing them back** is a change of
  the narrator's (`revive`) that the
  Keeper must read too, like any other.
  The ledger refuses it without the
  things, on the player's own sheet. One
  that comes after the time, by the
  Keeper's minutes, never counts,
  whatever was told.
  If the Keeper's reading can't be used,
  or they disagree and the judge's ruling
  can't, the turn is kept to be tried
  again: no one comes back unread.
- **They come back** with half of their
  innermost layer, the rest broken, their
  lasting harm gone, their pools and
  needs as they were, the weakened skill
  2 lower (or the layer a quarter
  smaller) and the mark as a passive. The
  mark is always added, beside a skill of
  the same name or past the most they can
  learn. The
  player has them again, and whoever
  sought the way travels with them.
- **Whom to go on as**: anyone with a
  sheet who's still in the fight, met
  earlier or not; no crowds. Someone only
  in the Journal has no sheet, so isn't
  offered: nothing is made up. The
  choice is one tap, and the Keeper makes
  a sheet still missing first.
- **A foe or a stranger** doesn't get the
  fallen's companions, and no one looks
  for a way back any more.
- **Pools, needs and the carrying limit**
  aren't on other people's sheets, so
  someone new starts without; the
  narrator can give them.
- **Bonds in the Journal** were the
  fallen's. They're cleared for someone
  new, told to the narrator, and put back
  if the fallen return, who takes on none
  of the seeker's.
- **The fallen's things** lie with them,
  and can be taken like anyone's. What's
  taken isn't there when they return.
- **A second death on the way back** is
  final. If whoever seeks it dies, a
  companion can carry on the search.
- **With no one to go on as and no way
  back**, the story ends, as before.
- **The end** asks once more, as it can't
  be undone.
- **The character's name**: the app didn't
  have one, so the narrator gives it as it
  tells the death.

## How a turn runs

Today (`TurnRunner`, `ModelNarrator`).
Each arrow to a model is one request;
every tool call the narrator makes ends
its answer, so it's asked again with the
result:

```
Player     App            Narrator  Review
  |--turn-->|                 |        |
  |         |--turn, sheet--->|        |
  |<--words-|<--words, roll---|        |
  |         | rolls the d20   |        |
  |         |--the result---->|        |
  |<--words-|<--words, change-|        |
  |         | stages it       |        |
  |         |--staged-------->|        |
  |<--words-|<--words, finish-|        |
  |         |--the told turn---------->|
  |         |<--changes it read--------|
  |         | same: saved     |        |
  |         | not: the narrator        |
  |         | corrects once, it's      |
  |         | reviewed again, then     |
  |         | the judge settles it     |
```

Agreed (G9, G40, G41): a quiet turn
makes the same requests, with the Keeper
in the review's place, and the minutes
come back with what it read. When the
player is hurt or in trouble, the
Guardian is asked at the same time as
the Keeper:

```
Player   App (Scribe)   Narrator   Keeper  Guardian
  |<-words-|<-words, finish-|         |       |
  |        |  "an arrow", d8|         |       |
  |        |--the told turn---------->|       |
  |        |--the blow, the layers----------->|
  |        |<-changes, minutes--------|       |
  |        |<-"grit, d4"----------------------|
  |        | rolls both, saves        |       |
  |<-line--| grit -3        |         |       |
  |--turn->|--turn, grit -3>|         |       |
```

- The dice are rolled once, when the
  turn is saved, whether or not the
  narrator had to correct it first.
- **If the Guardian's answer is missing
  or can't be used**, no harm is saved
  on that alone: a failed request must
  not turn immunity into a wound, or
  kill. With no answer, the turn is
  kept, unsettled, so it can be tried
  again. One that can't be used is
  asked for once more, then the blow is
  dropped (G45).
- A blow that leaves nothing in any
  layer asks the judge, then the
  narrator to tell how it ends ("Death
  and after"): rare, and the one place
  a blow adds requests.

## Combat without turns

Agreed: exchanges (G14), each ending on
the blow, if there is one (G9). Built in
0.11.0 as proposed, to be confirmed by
playing (what was chosen while building
is at the end):

- **An exchange is one turn of the
  story**, played with the calls any
  turn makes, however many are in the
  fight. It runs until the player has
  something new to decide: a few
  seconds in a brawl, an hour in a
  siege. The Keeper's minutes cover
  it.
- **The player's plan covers the
  side**: what they do, and what they
  ask of companions, who may do
  otherwise, by who they are.
- **What's rolled**: the player's own
  attempt on a d20, as today, and at
  the turn's end a list of blows, one
  damage die for each person hurt,
  foes included. The Guardian gives
  a defense for each of the player's
  side in its one call, and the Keeper
  for each foe. Others roll beside the
  player, in the same call, where each
  could fail for themselves (G15); a
  crowd rolls once, as one. The rest of what
  allies and foes do is told.
- **Numbers and odds** go into the
  dice: more foes, a larger die; a
  good position, a better defense.
- **Fights end fast**: anyone may flee
  or yield, the player too, and a foe
  may fall in one exchange if the
  plan earns it (G25), and a fight picked
  against the odds can kill.
- **The judge** settles what the
  narrator and the Keeper read
  differently, never the dice.
- Everyone in it has a sheet (G13).

Chosen while building, open to change:

- **The narrator brings someone in** by
  name (`enter`), with who they are in a
  few words and how many. The Keeper
  makes the sheet: one to three layers,
  two or three skills and what they
  carry. Someone the narrator hits
  without bringing in comes in by
  themselves.
- **Sheets are made while the player
  reads.** The next turn waits for one
  on its way, 30 seconds at most. If a
  blow hits someone who has none yet, the
  sheet is made before the dice, which
  adds a request to that turn. The
  Keeper isn't told what the player is
  doing.
- **What the story told comes first**: the
  Keeper's sheet only adds to it.
- **Who leaves keeps their sheet** as it
  was and comes back with it, a
  companion who parts too. Twelve at
  most are there at once, and 24 kept
  with those who left.
- **One blow each**: at most one for each
  person hurt in an exchange, and none
  for someone already out of the fight.
  Several foes on one person are one
  blow with a larger die.
- **The view of the play counts for the
  character's side**: it helps their
  defense, and adds to the harm their
  foes take.
- **Nothing left in any layer** puts
  anyone else out of the fight, and the
  narrator tells how. Only the
  character's life is the judge's.
- **A crowd's layers are for all of it**.
  As they go, fewer stand: with half
  left, half the guards are still up.
  The narrator is told how many.
- **A plan that ends a foe** (G25) is a
  blow marked deadly. The Keeper agrees
  by saying it meets no defense. If it
  doesn't, the judge decides, and if the
  judge finds a defense the blow is
  rolled like any other.
- **An answer that can't be used**: for a
  foe the Keeper is asked once more, then
  the foe is met plainly (their outermost
  layer, a d4). For the character's side
  it's as before (G45): no harm. A sheet
  that can't be read twice is a plain
  one, with grit only.
- **What a foe has isn't on any screen**:
  the player sees the lines in the story
  and what the narrator shows. What's
  hidden, and searching for it, is
  below. Companions' layers are on the
  character screen.
- **Needs and harm that lasts** stay the
  character's.

## Creativity over dice

Agreed: the dice stay (G10, G15), and
what the player thinks of moves them:
a better defense for an idea that would
work (G11) and any roll easier (G20),
as the narrator alone judges.

## Hidden things in a place

Agreed: G13, G19, G27, G37. Proposed,
to be confirmed:

- **One kind of sheet** for the
  character, companions, foes and
  places: layers, strengths and things
  held. A place's layers are what
  stands in the way (a door, a ward,
  ice over a lake).
- **A place has spots** the player can
  see (the hearth, a lockbox, the
  guard by the door). A hidden thing
  belongs to one, with what it takes
  to find it. A trap is a hidden thing
  with a damage die.
- **The narrator gets what's in plain
  sight**, as the Keeper wrote it,
  small signs included (scratches by
  the hearth). It isn't told what a
  sign means, or which spots hide
  something.
- **Finding it**: the narrator names
  the spot the player's words reach
  and how they go about it. The Scribe
  looks it up, does any roll itself,
  and answers only with what the
  character may now know: the thing,
  if what it takes has been met; what
  anyone there would see (the box is
  locked); or "nothing found". No
  request to a model. The Keeper
  checks the telling against the whole
  sheet.
- **The answer never gives a secret
  away**: not that something is there,
  nor what it would take. A failed
  search and a spot with nothing made
  both come back "nothing found", with
  a roll for either, and are told as
  not finding, not as proof it's
  empty. Nor does the Journal, or a
  correction the Keeper asks for, say
  more.
- **The test for it**: two guards, and
  a clue that points to the second.
  Search the first; save and open the
  story again; search the second. The
  key stays where it was made, and
  neither what's sent to the narrator
  nor the Journal has it before it's
  found.
- **Where nothing was made** (G27),
  the narrator fills it in with
  ordinary things: string in a drawer,
  dust behind a tapestry. Not with
  what would matter (a key, a cure, a
  weapon, a clue, real money): that
  only comes from the Keeper, whose
  check at the turn's end catches it.
- **Once told, it's true** (G37): what
  the narrator filled in is written
  into the place's sheet, and nobody,
  the Keeper and the Joker included,
  changes it afterward behind the
  player's back.
- **Taking it** moves it from one
  sheet to another in the ledger, so
  nobody can take what isn't there, or
  the same thing twice.
- **Caution pays**: hints reach the
  characters who'd notice (strengths,
  a scan, asking first).
- **Crowds** share one sheet ("six
  guards"), with what only one of
  them has marked as theirs.
- **Only the place at hand** goes to
  the models; places the player has
  been in are kept as they were, up to
  a limit.

Built in 0.13.0: what people have on them
(G19, G21). Places, their spots, traps
and hints: 0.14.0, below. Chosen while
building, open to change:

- **The Keeper marks what's hidden** as it
  makes a sheet, with how hard it is to
  find (2 to 25) and where it is. What's
  marked is kept apart: the narrator, the
  Guardian and every screen see the
  sheet without it, a companion's too.
- **A search is a tool of its own**
  (`search`), beside `roll`: whose
  things, who goes through them, the
  skill it leans on. The app rolls one
  die. What the total reaches is found
  and is on their sheet from then on.
- **Its line in the story** says what was
  found or "nothing found", which reads
  the same for a poor roll and for
  someone with nothing to hide. It never
  says how hard the thing was to find.
- **Doing it unnoticed** (picking a
  pocket) has the narrator's difficulty
  too, on the same die. If that fails
  they're caught at it and find nothing.
- **Once a turn** for one person by the
  same hands, so it isn't rolled until it
  works.
- **In a crowd** the Keeper can say only
  one of them has a thing. The app draws
  which, by a die nobody sees. Each
  search is of the next ones not searched
  yet, and starts over after the last.
- **Someone with no sheet yet** gets one
  before the die is rolled. The Keeper
  isn't told what the player tried. If it
  can't be reached the turn is kept.
- **What a search found stands**, whatever
  becomes of the turn's other changes in
  a correction or the judge's ruling.
- **Taking it** is a change like any
  hand-over. In the turn it's found, the
  app refuses anyone more of it than was
  taken from whoever had it, whether the
  narrator, a correction or the judge
  says so. In later turns it's theirs
  like the rest of their things.
- **The Keeper's check** and the judge see
  what's hidden, so a turn that tells of
  finding what no search found is put
  right. What the Keeper says of it is
  read by others, so the app leaves out a
  question, a change, a way back or a
  piece of evidence that names a hidden
  thing.
- **Whoever the player goes on as** after
  a death knows what they hide: it's
  among their things then.
- **Only things are hidden so far**. What
  someone knows or lies about isn't on
  their sheet; the narrator plays that.

Built in 0.14.0: places (G17, G18, G27).
Chosen while building, open to change:

- **A spot is a sheet** like a person's:
  what's on it, what's hidden there, and
  what's in the way as layers. The
  narrator gets it without what's hidden.
- **`search` takes a spot** as it takes a
  person, once a turn by the same hands.
  What's in the way comes first: the app
  refuses the search and says what bars
  it, as anyone can see that.
- **A look round the whole place** is a
  search too. It shows the signs of what's
  hidden (scratches by the hearth), at 5
  less than finding it takes, and never
  says what they're signs of. Signs plain
  to anyone are in the spot's own words.
- **A trap goes off** on whoever goes
  through its spot and misses it, or takes
  or opens something there with nobody
  having found it. It's a blow the turn
  ends on: the Guardian and the dice
  settle it like any other, in place of
  any the narrator had for them. A search
  that finds it makes it harmless. One
  goes off on each character in a turn at
  most: a `change` takes from one spot,
  and whoever was caught goes through no
  other until the next turn.
- **A spot nobody made** has nothing, by
  the same line as any other, and is on
  the place's sheet from then on (G37).
  The narrator can also note a spot, or
  what changed at one, with `spot`.
- **What was looked through stays as it
  was.** If the hidden things come in
  after a spot was searched, that one
  gets none.
- **The Keeper's check says where the
  character ended up**, if the story moved
  them without the app. The app then has
  them there, or asks for that place to
  be made. Those who were here stay
  behind, but whoever the story brought
  in that same turn is taken to be where
  it is now.
- **A spot and a person may share a
  name**: a search is of the one meant,
  and taking something is from whichever
  has it, the person first.
- **No screen lists a place** yet: the
  story shows only "Now at:" and the
  name.

## Quests

Agreed: G30, G31, G33. Proposed, to be
confirmed:

- **In the Journal screen**, above
  people, animals and things: active,
  done, and let go. A quest shows its
  name, who asked, and what the
  character knows of it so far.
- **Taking one is the player's**: an
  offer in the story isn't a quest
  until they accept, and they may drop
  it. A few active at most.
- **The narrator is told the active
  ones**, as the player knows them,
  and that it may nudge toward them.
  With none it's told to let things be
  calm. It never makes up trouble of
  its own: that comes from the Keeper.
- **The Keeper's events have a time
  and a place** (the market, noon,
  day 3). When the clock gets there
  and the player is there, the Scribe
  tells the narrator, who learns of it
  only then. No request to a model.
  If the player is elsewhere it
  happens without them.
- **What they do is the answer**:
  staying to help takes the quest up,
  running leaves it to end by itself.
  Signs come first where there'd be
  any (stalls closing early), so
  caution pays here too.
- **The story has a clock**: the
  Keeper's minutes, added up from the
  start. The Keeper gives a quest its
  times by it (the goods are sold at
  midnight), and what happens if
  nobody comes.
- **Getting there takes what it
  takes**: the Keeper says how far a
  place is, on foot, so a walk can't
  be told shorter than it is, and a
  horse or a ride matters.
- **Left alone, a quest ends itself**:
  at its time the Scribe marks it so and
  tells the narrator what came of it,
  to reach the player as news, a
  rumor, or the people who did it.
- **The Journal shows a time** only if
  the character knows it.
- **Steps are found, not listed**: a
  new line appears as the character
  learns something.

Built in 0.16.0. Chosen while building,
open to change:

- **When they're made**: between turns, in
  a request of its own, one or two at a
  time. It's asked at most every five
  turns, and every fifteen while the
  character is on one or two are waiting
  to be found. What the story has offered
  already is made first. Up to four wait;
  past that the oldest one not heard of
  goes.
- **What the narrator hears**: how word of
  it could reach the character, one quest
  at a time and where it can be heard, to
  tell once in passing. What's really
  behind a quest goes only to the Keeper,
  who makes its place by it, under the
  name the quest gave.
- **What the character knows** is what
  reached them. Someone who walks into it
  knows what they saw, not who was asking
  about it elsewhere, or until when.
- **Three at once** at most. One let go may
  be taken up again until its time is up.
  What they do about a quest isn't
  something the Keeper's check argues
  over, so a corrected turn keeps it.
- **Signs** show from two hours before.
  What happens is told once, on arriving
  or when its time comes. It finds someone
  who stayed there even if they slept
  through it, or who came early and
  waited; coming too late doesn't count.
- **A quest they're on** doesn't end around
  them while they're at its place, if they
  came in time. Once they leave after its
  time, it ends. What came of it is told
  the turn after, and only then does the
  Journal say so.
- **The Journal's time** is how long until
  it starts, or how long is left: the
  story's clock isn't shown anywhere.
- **Getting there** takes at least the way
  on foot: what an exit says, the shortest
  known way, or the Keeper's word for a
  new place. The narrator says how many
  times faster they go on a horse or by
  car, and the app divides.
- **What the app refuses**: a quest that
  could never be come across, one with a
  time and no ending, a name used before,
  and words that name a hidden thing.
- **Going on as someone else**: a companion
  who was there keeps the quests. For
  anyone else they're open again, and
  still to be heard of or walked into.
- **The story may still offer something**
  the Keeper hasn't made. It can be done,
  but it's in the Journal's quests only
  once the Keeper has made it one.

## Times of peace

Agreed: G32, G48. Riddles, a story told a
line each, guessing games, casting lots:
whoever plays does it as who they are,
and time passes. Proposed, to be
confirmed by playing:

- **Who plays sets what it can earn.** A
  friend: a stronger bond. An innkeeper:
  some gold, or a meal. Strangers: what
  each of them puts in. Or something else
  the story suggests, or only a good
  evening.
- **Nothing comes from nowhere.** What's
  won is something the other one has, and
  passes through the ledger like any
  hand-over. The player can lose what
  they put in.
- **The stake is said before the game**,
  in the story, and is the player's to
  take or leave.
- **Chance is rolled by the app**: lots,
  dice and cards. A game of wits goes by
  what the player says: the narrator
  settles the answer before they guess,
  and keeps to it.
- **It can't be milked.** Someone who lost
  enough, or has had their fun, stops.

Built in 0.17.0. Chosen while building,
open to change:

- **A game is set, then played.** The app
  refuses to play it in the same turn,
  unless the player said they'd play for
  just that. A riddle's answer is settled
  when it's set, always a turn before the
  guess. It's in no screen. One that's set
  can't be changed, only played or called
  off.
- **The app draws** a number from 1 to 20
  for each, no two alike, and the highest
  wins. No skill counts: it's luck. The
  story and the dice history show every
  number. Where skill decides (darts, a
  bluff), the narrator rolls for it as for
  anything else, then says who won.
- **What's put in** must be on the sheet
  of whoever puts it in, and the app hands
  it over when the game is settled: the
  winner takes what each of the others put
  in. If some of it is gone by then, what's
  left. Something no sheet has (a hot
  meal, a song, a secret) is a favor: the
  story's to give, never money or a thing.
- **Enough** is three games with the same
  person in twelve hours of the story, or
  two that cost them something. Then they
  stop, as they would.
- **A bond** is the narrator's to deepen in
  the Journal after a game, in words: the
  app has no number for it.
- **A game goes by itself** when someone
  in it leaves, or after ten turns
  unfinished. Nothing is lost by leaving.
- **When one comes up** is the narrator's
  to judge: told to offer in quiet hours,
  never in danger, and not to press it.

## Exits and backrooms

Agreed: G26. Proposed, to be confirmed:

- **An exit** has what the player can
  tell of it from this side (a damp
  stair, music behind the door) and
  how far it goes.
- **A foundation** is enough to walk
  in on: the place's name and look,
  its spots, who's in plain sight, its
  own exits. One request lays them for
  all of a place's new exits.
- **The rest is filled in on arrival**,
  in the background while the player
  reads: what's hidden, what people
  carry. So nothing is spent on rooms
  nobody enters.
- **Ready to enter isn't ready to
  search.** Until the rest is in, the
  place is marked unfinished. A turn
  that searches, takes, or asks
  someone there for what they know
  waits for it, and isn't answered
  "nothing found" (G27) meanwhile. The
  Keeper isn't told what the player
  tried. If its request fails, it's
  asked again; the turn is kept, to
  send again.
- **Into the backrooms** goes a place
  the player has left behind without
  seeing it or being told of it.
  Anything they saw, heard of or were
  promised stays where it is.
- **Out of them**: the Keeper is given
  the backrooms' names and picks one
  that fits what the exit promised,
  changing small things to suit. If
  none fits, it makes a new one.
- **Kept to a number** (say 20), the
  oldest dropped first, and only for
  the story they were made in.
- **What a turn waits for**: an exit
  not ready yet, unless a backroom
  fits, and an unfinished place being
  searched. Nothing else.

Built in 0.14.0. Chosen while building,
open to change:

- **Going somewhere is a tool**
  (`travel`): by an exit, back to a place
  they know, or toward one no exit leads
  to. Companions come along; everyone
  else stays, and is there again on the
  way back. A way back is added by the
  app.
- **After each turn** the Keeper makes what
  the story needs next, up to three
  requests, one at a time: the place at
  hand, what's hidden there, then what
  lies behind its exits. The next turn
  doesn't wait. What comes in meanwhile
  is put in once that turn is over, if it
  still fits.
- **Which backroom fits is the Keeper's
  to say**, so a turn that needs an exit
  not ready yet waits for that one
  request either way. The app holds it to
  the ones that are free, each used once.
- **What people carry** is made as before,
  with their sheets, once they're met.
- **Kept**: 24 places they've been in and
  20 they haven't, the oldest dropped
  first, never one that holds what the
  character left (since 0.18.0). An exit
  to a dropped one is made anew. What's
  "told of" is a place whose name was in
  the story or the Journal.
- **If the Keeper's answers can't be
  used** twice, the turn goes on with a
  plain place with nothing in it. If it
  can't be reached, the turn is kept.

## Building it (proposed)

One pull request a step, each playable
on its own. All are built before any is
played (G47), then played at once.
Version
0.<step>.0 each; the first is 0.8.0.

1. **Strengths and rolls for several**
   (G15, G16, G20). Built in 0.8.0, not
   played yet. Numbers on skills,
   the same list for companions, a roll
   that takes several people, lines for
   each in the story. First, as every
   later step rolls with it.
2. **Damage and defense** (G4, G8 to
   G12, G24, G38, G40, G41, G44, G45).
   Built in 0.9.0, not played yet. The
   turn ends on the blow. Today's
   review becomes the Keeper's check,
   and the Guardian is new: its first
   request gives the defense. The
   judge rules on a fatal blow, spared
   or final; final ends the story
   until step 5. The character only.
   The riskiest for how it plays, so
   early.
3. **Needs** (G1 to G3, G5, G6, G23).
   Built in 0.10.0, not played yet. The
   minutes and the story's clock,
   hunger and rest, their words on the
   character screen, strengths that
   fade with years, skills that come
   back their own way. After 1 and 2,
   as a low need weighs on rolls and
   can deal harm.
4. **Sheets for companions and foes**
   (G13, G14, G22, G25). Built in
   0.11.0, not played yet. Layers,
   strengths and things for each,
   made by the Keeper (G17), blows
   for anyone, fights in exchanges,
   crowds on one sheet.
5. **Death and after** (G42, G43, G46).
   Built in 0.12.0, not played yet.
   Ways back, and going on as someone
   else, once others have sheets to
   take over.
6. **What people hide** (G19, G21).
   Built in 0.13.0, not played yet.
   What's kept and not shown, stealing
   and searching settled by the ledger.
7. **Places** (G17, G18, G26, G27).
   Built in 0.14.0, not played yet.
   Places made by the Keeper while the
   player reads, hidden things, traps,
   finding them.
8. **The Joker** (G35 to G37, G39, and
   the dark bargain of G46). Built in
   0.15.0, not played yet. What it does
   between turns, the Guardian's
   bargains with it, and its gust before
   a ruling.
9. **Quests** (G30, G31, G33). Events
   and distances; made by the Keeper,
   taken by the player, kept in the
   Journal; the narrator told what to
   nudge toward, and to be calm with
   none. Built in 0.16.0, not played yet.
10. **Times of peace** (G32, G48): games
   with whoever is there, for what the
   story makes of them. Built in 0.17.0,
   not played yet.

Decided later, when its step comes:

- A full sheet for everyone in a crowd
  (G22): maybe a setting.
- The numbers (how long a need lasts,
  die sizes, how often the Joker
  stirs): starting values with each
  step, tuned from play.

Each step carries its tests, its
snapshots and the sample story's part.
Stories already begun needn't open
after a step: nothing has to work with
older saves until 1.0.0 (the
maintainer, 2026-12-29). A step is
started when the decisions it names are
settled.

What to watch while playing (agreed by
the maintainer, 2026-12-29): how long
a turn takes (19 seconds typical on
build 25, 39 to 62 when corrected), as
each step gives the models more to
read; and how often a turn is
corrected.
