# More game: the plan

A plan in the making for the ideas in
[Roadmap](ROADMAP.md) ("More game"),
talked through one at a time with the
maintainer from 2026-12-28. The
maintainer's own words on each idea are
in [Feedback](FEEDBACK.md) (build 25).

Nothing here is built. A part is agreed
only where it says so; an open decision
is the maintainer's, and nothing that
depends on one is started before it's
answered.

Order of the talk, each leaning on the
one before: needs, layers, combat,
dice, hidden things.

## Open decisions

- [ ] **G1. What moves a need.** The
  maintainer turned down the narrator
  reporting time passed every turn
  (see "Needs"). Options:
  (a) nothing counts time; only when
  hours go by in the telling (travel, a
  night, a long wait) the narrator
  says so in one step with a rough
  span, and the app worsens hunger and
  rest by a fixed amount for it; heat
  and cold move only when the narrator
  says the place does it;
  (b) the narrator moves each need a
  stage itself, with a reason, and the
  review checks it;
  (c) the app counts turns;
  (d) the review says it (the
  maintainer's idea, 2026-12-28: "the
  same way the narrator is responsible
  for deciding roll difficulty"). The
  review already reads every turn as
  told, on its own, and reports what
  it changed (`Review.swift`); its
  report gains how much time the
  telling showed passing (none, hours,
  half a day, a night or more), and
  whether the place chilled or
  overheated the character. The app
  worsens the needs by a fixed amount
  for that. The narrator reports
  nothing and is only told each need's
  stage on the next turn.
  Recommended: (d). The narrator can't
  forget it, as it could in (a) and
  (b); it costs no extra request, as
  the review runs anyway; and time
  passes only if the player was told
  it did, since the review sees the
  text alone. Known limits: nothing
  checks the review's reading, where
  the narrator's changes are checked
  by the review (coarse spans keep a
  wrong one small); a turn whose
  review fails is saved without one,
  so no time passes on it; and the
  narrator shows a need a turn late,
  as it moves after the telling.
  (c) is what the maintainer's point
  rules out: fifty turns can be an
  hour. Blocks: the needs design.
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

## Needs: hunger, rest, heat and cold

Proposed, not agreed:

- A need is a pool with a mark that it
  is one. The story's opening names
  them for the character, as it names
  pools: an android has a battery, an
  elf may have no sleep, a lava
  creature no heat. No fixed list.
- Restoring goes through the ledger:
  eating uses up food the character
  carries, sleep needs somewhere safe,
  shelter or the right clothes stop
  the cold. The review checks it as it
  checks other changes.
- Neglect comes in stages (fine, low,
  critical). The narrator is given the
  stage each turn and shows it in the
  telling (peckish, then weak). Only
  neglect kept up kills.
- Nothing new on the story screen.

Decided:

- No time report on every turn (the
  maintainer, 2026-12-28): "Sometimes
  50 turns could play out in the span
  of an hour passing, during which
  hunger may not change much." What
  moves a need instead is G1.

## Layers

Not talked through yet.

## Combat without turns

Not talked through yet.

## Creativity over dice

Not talked through yet.

## Hidden things in a place

Not talked through yet.
