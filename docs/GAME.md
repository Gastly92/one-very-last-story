# More game: the plan

A plan in the making for the ideas in
[Roadmap](ROADMAP.md) ("More game"),
talked through one at a time with the
maintainer from 2026-12-28. The
maintainer's own words on each idea are
in [Feedback](FEEDBACK.md) (build 25).

Nothing here is built. A part is agreed
only where it says so ("Decided"); an
open decision is the maintainer's, and
nothing that depends on one is started
before it's answered.

Order of the talk, each leaning on the
one before: needs, layers, combat,
dice, hidden things.

## Open decisions

- [ ] **G3. What a low need costs
  before death.** Options: harder
  rolls; pools that refill less;
  skills the narrator may refuse; harm.
  A rough preference is enough until
  dice (below) are talked through.
  Blocks: the rules sent to the
  narrator.

- [ ] **G4. Heat and cold now, by one
  more number from the review?** The
  maintainer asked why not now
  (2026-12-28). Claude had recommended
  later only because they follow the
  place and what's worn, not time, so
  they need a rule of their own.
  Options: (a) now, by this rule: with
  the minutes, the review gives how
  harsh the place was for this
  character as dressed, from -20
  (deadly cold) through 0
  (comfortable) to 20 (deadly heat);
  (b) later. Recommended: (a). The
  rule is small, and what's worn makes
  the inventory matter. Known limit:
  the review has to weigh clothes,
  shelter and the character's nature
  itself, and nothing checks it, as
  with the minutes. Blocks: the
  review's report and how much the
  first needs change holds.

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

## Needs: hunger, rest, heat and cold

Agreed parts are under "Decided" (G1).
The rest is proposed, to be confirmed:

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
- **What the review reports.** With
  the changes it reports today: the
  time the telling showed passing
  since its last reading, in minutes
  (G5), and any eating or sleep it
  read, to check the narrator's.
- **The formula** (the app's, like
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
  it as a change, with how much (G6),
  in the call it makes today: `change`
  with a `restore` effect, which
  already takes a pool's name and an
  `amount`. The `use` of the food goes
  in the same call. New work: the
  review isn't told the pools and is
  told not to report `restore`, so it
  must be given the needs and report
  `restore` for those (its `report`
  already takes the same effects);
  and the small line a change leaves
  in the story shows no number for a
  need, only its word (G2), if any.
  the review reads the telling for
  the same; a mismatch goes the way
  of any other (the narrator's
  correction, then the judge). Food
  the character carries is used up
  through the ledger as an item used.
- **Heat and cold** (if G4 is (a)).
  One reading for both, with
  comfortable in the middle. The app
  moves it toward cold or heat by the
  review's number and the minutes, so
  a blizzard chills in minutes and a
  brisk evening takes hours; at 0 it
  eases back to comfortable with time.
  So the narrator restores nothing:
  a fire, a coat or a doorway shows in
  the next number. One turn moves it
  one stage at most, as with the other
  needs. The opening says what the
  character ignores (a lava creature,
  heat).
- **The word shown** (G2). Proposed
  reading of "dynamic": the story
  writes the words, as it writes an
  item's note. Naming a need, it gives
  a word for each stage that fits the
  character (a battery: "Charged",
  "Running low", "Nearly drained"),
  and the narrator may reword them as
  the story goes. The app picks the
  word by stage, so what's shown
  always matches the formula.
- **Nothing new on the story screen.**
- **Saves.** A story begun before
  needs has none, and plays as today.

## Layers

Not talked through yet.

## Combat without turns

Not talked through yet.

## Creativity over dice

Not talked through yet.

## Hidden things in a place

Not talked through yet.
