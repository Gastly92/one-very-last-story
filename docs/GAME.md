# More game: the plan

A plan in the making for the ideas in
[Roadmap](ROADMAP.md) ("More game"),
talked through one at a time with the
maintainer from 2026-12-28. The
maintainer's own words on each idea are
in [Feedback](FEEDBACK.md) (build 25).

Nothing here is built. A part is agreed
only where it says so ("Decided"); an
open decision
is the maintainer's, and nothing that
depends on one is started before it's
answered.

Order of the talk, each leaning on the
one before: needs, layers, combat,
dice, hidden things.

## Open decisions

- [ ] **G2. What the player sees of a
  need.** Options: numbers like a pool
  ("4 of 10"); a word for its stage
  ("Hungry"); nothing but the
  narrator's hints. Recommended: a
  word, on the character screen only:
  subtle, as asked, yet the player can
  check. Blocks: the character screen
  and how coarse a need is stored.
- [ ] **G3. What a low need costs
  before death.** Options: harder
  rolls; pools that refill less;
  skills the narrator may refuse; harm.
  A rough preference is enough until
  dice (below) are talked through.
  Blocks: the rules sent to the
  narrator.

- [ ] **G4. Heat and cold in the first
  version?** The maintainer's notes on
  G1 speak of hunger and tiredness
  only. Options: (a) hunger and rest
  first, heat and cold later; (b) all
  together. Recommended: (a). Heat and
  cold follow the place and what's
  worn, not time, so they need their
  own rule; hunger and rest share one.
  Blocks: how much the first needs
  change holds.

- [ ] **G5. How the review says the
  time.** The maintainer, 2026-12-28:
  unsure about spans; the narrator
  "just sets a difficulty, which is a
  single number for a dice roll", and
  the review could do as much.
  Options: (a) one number, the minutes
  the telling showed passing (0 for
  none); (b) one number, in hours;
  (c) a span from a list. Recommended:
  (a). It is one number, as asked.
  Hours would round a short turn to 0,
  so a long crawl of short turns would
  never add up to a meal missed;
  minutes add up. The app keeps the
  time since the character last ate
  and last slept, adds the number to
  both, and reads each need's stage
  from it. Blocks: the review's report
  and what a need stores.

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
  since its last reading (how it's
  said is G5), and whether the
  telling showed the character eat (a
  bite, a meal) or sleep (a nap, a
  night).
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
- **Restoring.** A meal the telling
  shows fills hunger, a bite part of
  it; food the character carries is
  used up through the ledger, as the
  review already reports an item
  used. A night's sleep fills rest, a
  nap part of it.
- **Heat and cold.** See G4.
- **Nothing new on the story screen.**
  What the character screen shows is
  G2.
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
