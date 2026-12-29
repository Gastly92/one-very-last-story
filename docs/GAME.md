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

- [ ] **G8. What harm lands on, if
  layers go.** Options: (a) one
  condition for the character, shown
  as a word the story writes (a needs-
  like stage: "Unhurt", "Limping",
  "Barely standing"), nothing named in
  between; (b) keep layers as they
  are; (c) nothing kept: the narrator
  remembers wounds from the story.
  Recommended: (a). It drops layers as
  the maintainer leans to, works as
  needs do, and the app still knows
  how near the end is, which with (c)
  only the narrator would. Armor and
  wards stay as items and skills that
  make the narrator's harm smaller.
  Blocks: harm, G3 and what the
  character screen shows.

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

## Needs: hunger and rest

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

## Harm from the world

Agreed: anything that happens to the
character can hurt them, with no fixed
list and no meter for any one cause
(G4). Proposed, to be confirmed:

- The narrator stages it as `hurt`, as
  today, with how bad it is from 1 to
  20 (1 a bruise, 20 what no one like
  this character survives), the scale
  used for rolls and meals. The review
  reads the telling for the same, as
  it does harm today.
- The narrator weighs who the
  character is and what they wear or
  carry: a fur cloak in a blizzard, a
  lava creature in a fire (no harm at
  all), a helmet under a rock slide.
- Lasting cold or heat is the narrator
  hurting the character again as the
  story goes on, with a warning first
  ("your fingers go numb").
- What the harm lands on is G8.

## Layers

Being talked through: G8.

## Combat without turns

Not talked through yet.

## Creativity over dice

Not talked through yet.

## Hidden things in a place

Not talked through yet.
