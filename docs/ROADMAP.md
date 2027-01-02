# One Very Last Story: release roadmap

Each step is a proposed pull request, not an
approved deployment. See
[the release plan](PLAN.md) for architecture
and decisions. Follow
[AGENTS.md](../AGENTS.md) and
[REVIEWING.md](../REVIEWING.md). Keep the
existing Linux test job and existing MCP
client working. Use fixtures or a separate
staging environment for every check below.
The maintainer handles merges, hosting
approvals, external invitations, source
visibility and distribution.

## Where things stand

As of 2026-12-19:
- PRs 0–1: done before the repo's rename
  (TestFlight `v0.0.1-build1`).
- PR 2: #13, `v0.2.0-build2`.
- PR 3: #14, `v0.3.0-build3`.
- PR 4: #15, `v0.4.0-build4`. It also
  took TestFlight feedback: a growing turn
  box, and suggestions that play on tap
  (touch and hold to edit).
- PR 5a: #17, `v0.5.0`. Streaming and
  the tool loop against the scripted
  sample.
- PR 5b: #19. The ChatGPT adapter
  (decision 1: Sign in with ChatGPT), off
  behind its switch. No version bump:
  nothing changed on the phone.
- PR 5c: #20, `v0.5.1`: Sign in
  with ChatGPT in Settings (the page opens
  in a browser sheet, and the app catches
  the redirect on 127.0.0.1:1455), the
  Live narrator switch once signed in
  (which asks before it turns on), the
  model's name, a link to the plan's usage
  in ChatGPT, and each turn and sign-in
  error on screen. The ID token's
  signature is checked against OpenAI's
  published keys. Decision 2 is
  still open, so turning the live turn on
  for testers waits on it.
- PR 5c fix: #24, `v0.5.2`: the
  first try on a phone (TestFlight build
  5) stopped at ChatGPT's page, which
  refused the install's ID
  (`ext_agent_host_id`) as a bare UUID.
  It's now a UUIDv4 in `urn:uuid:` form,
  as OpenAI's plan-use page asks, and an
  ID kept by 0.5.1 is put in that form.
  Sign-in worked on TestFlight build 6.
- PR 5d: #25, `v0.5.3-build7`, merged
  2026-12-18 after Dot's sign-off. After
  the first real sign-in, the maintainer
  chose
  ChatGPT as the only narrator. The Live
  narrator switch and its question are
  gone: signed in, ChatGPT plays every
  turn; signed out, an adventure asks you
  to sign in under Settings instead of
  playing. The scripted sample plays only
  in UI and snapshot tests. Settings
  picks the model from the ones the plan
  lists (the pick is kept, and the first
  is used if it's no longer listed).
  Reading the plan's remaining usage, and
  opening the usage page in the ChatGPT
  app, aren't documented by OpenAI, so
  the usage link stays a web link.
  Before the first turn, an adventure says
  once that ChatGPT plays on your plan,
  with Continue and a Manage usage link
  (skipped if 0.5.2's switch was on).
  Signed out, an unfinished turn offers
  sign-in (and Discard if nothing was
  rolled), not Finish. A model lookup that
  comes back after switching accounts is
  dropped. The story footer no longer
  calls the adventure a scripted sample.
- PR 5e: #27, `v0.5.4-build8`, merged
  2026-12-19 after Dot's sign-off. ChatGPT
  reviews live turns too. Until now the
  sample's scripted reviewer read every
  live turn as changing nothing, so a
  turn that spent or gained anything
  ended disputed. `ChatGPTReviewer` sends
  one streamed, unstored request per
  review with the picked model, and its
  one tool call reports the turn's
  changes or asks the player a question
  (two at most a turn; asked again, the
  turn stays unfinished, as saved, to
  finish, or discard if nothing was
  rolled). When the review
  disagrees, the narrator
  still keeps its text (no ChatGPT
  correction yet), so a second
  disagreement is disputed.
- PR 5f: #29, `v0.5.5-build9`, merged
  2026-12-19 after Dot's sign-off. ChatGPT
  corrects a turn its review disagrees
  with, once, through
  `Narrator.reconcile` (PR 4's "retry
  reconciliation once"). One streamed,
  unstored request
  (`Models/ChatGPTCorrection.swift`)
  shows the narrator the turn, the
  player's answers to the review's
  questions, its settled roll costs, its
  own changes and the review's reading.
  Its one tool call, `correct`, gives
  all its changes and, if it rewrites
  it, the turn's text in its parts
  between rolls, so each roll still
  shows where it did. The rolls and
  their costs stay. The corrected turn
  is reviewed again: if it agrees, it's
  saved; if not, it was disputed until
  PR 5h. An answer the engine can't use
  (no or a bad tool call, changes the
  ledger or the order of roll costs
  refuses) spends the one try. A
  correction that never came
  (offline, usage) saves nothing, so
  trying again corrects again. Tested
  offline with fake ChatGPT answers.
  The maintainer's first dispute on
  build 9: a bell the story showed in a
  chest but never had the character
  take, rung the next turn.
- PR 5g: #30, `v0.5.6`, merged after
  Dot's review (placing steps in
  corrections, old saves' gold). On
  TestFlight in build 10. Gold is an
  item like any other (`gold`; what a
  seller takes is up to the story), and
  each item has a place the story sets
  (held, worn, sheathed, balanced on a
  head; the pack if none), shown under
  "On you" on the Character screen. The
  narrator infers places and takes up
  what the player uses from the scene
  (`move`, `add`); the review compares
  only what the character has. Saves
  from 0.5.5 open with their gold as the
  gold item.
- PR 5h: #31, `v0.5.7`, on TestFlight
  in build 10, merged after
  Dot's review (the check's moves
  ignored, the restaged outcome
  verified). No turn
  ends disputed any more: once the
  narrator's correction is spent (or
  refused), the reviewer's model judges
  the turn (`Reviewer.judge`, ChatGPT's
  tool `rule`) from the text, the
  player's answers and both readings,
  and the turn is saved with the
  narrator's text and rolls. The
  review's changes replace the
  narrator's only if they keep every
  roll's cost and the ledger takes them
  (the narrator's moves follow where
  they fit); otherwise, or if the
  ruling is unusable, the narrator's
  stand. A ruling that never came
  (offline, usage) saves nothing beyond
  the spent correction, so trying again
  asks the judge again. The disputed
  message and its screen state are gone.
- PR 5i: #32, `v0.5.8-build10`, merged
  after Dot's review (the notice covers
  pitches, blank or repeated
  suggestions, the idea kept, upgraded
  players told). + opens a
  new-adventure sheet: the player types
  an idea and Begin has ChatGPT write
  the opening (`Writer`,
  `Models/ChatGPTWriter.swift`, its one
  tool `begin`): a title, the first
  paragraphs, full health, a thorough
  kit with places, and the first
  suggestions. An opening the game
  can't start from (no title, health
  outside 1 to 100, an item listed
  twice, no suggestions) isn't taken,
  and the sheet asks to try again. The
  sample adventure stays a tap away.
  Signed out, Begin waits for a sign-in,
  and the idea is kept as typed, so it
  outlasts the sheet. Signed in, the
  plan notice shows first; it now
  covers writing adventures as well as
  playing turns, and one Continue
  covers both. Players who read only
  the turn-only notice, or agreed
  through 0.5.2's switch, see it again
  before their first Begin
  (`Narrators.needsPitchNotice`).
- PR 5j: #33, `v0.5.9`, merged after
  Dot's review (a surprise keeps the
  typed idea). Not on TestFlight yet.
  Cleanup
  from the maintainer's feedback on
  build 10 ([Feedback](FEEDBACK.md),
  points 1, 2 and 8): Surprise me on the
  new-adventure sheet has ChatGPT invent
  the idea; the lines about ChatGPT
  telling the story and the app rolling
  dice are gone; and the daily reminder
  is removed with its notification code.
- PR 5k: #34, `v0.5.10`, merged after
  Dot's review. A second
  call checks a new adventure's starting
  kit (feedback point 4;
  `Models/ChatGPTOutfit.swift`, tool
  `complete`): it sees the opening and
  the kit, and lists what the character
  would have that's missing, from the
  skin out. The app adds only new,
  named items with a count; it never
  removes or renames. A check that
  fails, or takes over 20 seconds,
  leaves the kit as written, so it
  can't stop or hold up an adventure.
  Counts in a kit run from 1 to 999,999
  (`Stack.most`), and the ledger now
  refuses a sum too big to count
  instead of crashing.
  The writer is also told to list
  underwear and every garment.
- PR 5l: #35, `v0.5.11`, merged after
  Dot's review. Story
  memory (feedback points 6 and 11;
  `Models/Journal.swift`,
  `Models/ChatGPTMemory.swift`). The
  narrator ends each turn (`finish`)
  with a short `summary` and, in `met`,
  the people, animals and important
  things the turn introduced or changed.
  The app keeps the summary with the
  turn and the rest in the journal
  (`Save.journal`: an entry per name,
  updated in place, at most 200), shown
  on the new Journal screen. Each
  request now carries the opening, the
  last 6 turns in full, and the newest
  older summaries and journal entries
  that fit a shared budget of 16,000
  characters (the journal at most 6,000
  of it), in place of the story's last
  24 lines. A correction may replace the
  turn's summary and its journal
  entries. No extra model call. Limits:
  turns from before this build have no
  summary, so they go in full only
  while they fit the 24 lines sent
  before; past the budget the oldest
  summaries drop out; the review
  doesn't check summaries or journal
  notes.
- PR 5m: #36, `v0.5.12`, merged after
  Dot's review.
  Companions' inventory (feedback point
  7; `Models/Party.swift`). Followers
  and allies carry their own things
  (`Save.party`, at most 12). The
  narrator's changes gain `join`,
  `leave` and a `who` on `add`, `use`
  and `move`; the ledger checks a
  companion's things as it does the
  character's, and someone given a
  thing joins the party. The Character
  screen lists each companion. Limits:
  companions have no health; a new
  adventure's opening can't start with
  companions yet (the narrator adds
  them in play); and the review checks
  only the character's own things, so
  a companion's are the narrator's
  word, checked by the ledger alone.
- PR 5n: #37, `v0.5.13`, merged after
  Dot's review. Skills,
  pools and growth (feedback point 9
  and item 6 below; `Models/Sheet.swift`).
  The character has pools the story
  names (`Save.pools`, at most 6, such
  as mana or stamina) and abilities,
  skills and passives (`Save.traits`,
  at most 30), shown on the new Skills
  screen. The narrator's changes gain
  `spend`, `restore` and `grow` for a
  pool, and `learn` and `forget` for a
  skill; the ledger refuses a spend the
  pool can't pay. The writer of a new
  adventure gives the skills and pools
  that fit the idea. Each request lists
  the pools and the newest skills that
  fit 4,000 characters. Limits: the
  review doesn't read pools or skills,
  so they are the narrator's word,
  checked by the ledger alone; rest
  and growth are the narrator's call,
  with no clock or experience points;
  nothing spans stories yet.
- PR 5o: #38, `v0.5.14`, merged after
  Dot's review. Item
  details and load (feedback point 10;
  `Models/Load.swift`). An item can
  have a note, a weight and how much
  more the character can carry with it
  (`Detail`); the character has a
  carrying limit (`Save.limit`). The
  narrator's changes gain `describe`
  and `limit`, and `begin` gives
  weights, notes and `carry`. The
  Character screen shows each item's
  details and the load against what
  the character can carry; over it
  they're encumbered, which the
  narrator is told to make matter.
  Each request lists the load and the
  newest items' details that fit 4,000
  characters. Limits: the ledger counts
  the load but doesn't refuse a
  pick-up, since a refused change
  fails the turn; details don't travel
  with a thing handed over (the
  narrator describes it again);
  companions have no limit; saves from
  before this build have no weights
  and no limit until the narrator sets
  them; the review doesn't read
  details.
- PR 5p: `v0.5.15`, merged. Look
  around (feedback point 3;
  `Models/ChatGPTPainter.swift`): the
  test of image generation. A row under
  an adventure's story opens a screen
  that asks ChatGPT for one picture of
  the scene (the Responses API's
  `image_generation` tool, on the same
  sign-in) and shows it, or what went
  wrong with the error itself. Limits:
  whether the plan allows it is unknown
  until tried on a phone; the picture
  isn't saved; each one sends the
  story so far and uses more plan usage
  than a turn. Result on build 11: the
  plan refuses image generation
  (`subscription_sharing_unsupported_capability`),
  so Look around comes out again and
  the portrait (point 5) and item
  images (point 10) are dropped.
- Build 11 (`v0.5.15`) is the first
  played since build 10; its feedback
  is in [Feedback](FEEDBACK.md).
- PR 5q: `v0.5.16`, merged. A turn
  that fails for a reason the app has
  no words for shows the error's code
  (its kind, never a name from the
  story) under "Couldn't finish that
  turn"
  (build 11, point 4), so a failure on
  the phone can be reported and fixed.
- PR 5r: `v0.5.17`, merged. Look
  around removed (build 11, point 3):
  the screen, the painter and its
  request, the row under the story,
  and its lines on the support and
  privacy pages.
- PR 5s: `v0.5.18`, merged. The
  dice screen is folded into the
  journal (build 11, point 2): a Rolls
  section at its end, newest first,
  with the count; the toolbar is down
  to Character, Skills and Journal.
- PR 5t: `v0.5.19`, merged. A step
  the app refuses is told to the
  narrator instead of stopping the turn
  (build 11, point 4): the turn saves
  each refusal with why
  (`Pending.refused`), the next request
  lists them, and the narrator calls
  again with what fits the sheet. A
  turn takes three; the fourth stops it
  with the error's code.
- PR 5u: #47, `v0.6.0`, merged. All ten
  points of the build 12 feedback
  ([Feedback](FEEDBACK.md)) in one PR:
  - New adventure: the idea box shows
    one of a few example ideas, the
    sample button is gone, Begin is the
    main button with Surprise me under
    it, and while ChatGPT writes, the
    sheet lists the steps and marks
    each as it's reached
    (`WritingStep`).
  - How it's told (`Style`): tone,
    how readily other characters go
    along, and reply length, picked per
    adventure on the New adventure
    screen (Surprise me uses them) and
    changed on the character sheet
    between turns.
  - Relationships: a journal entry can
    say what someone is to the
    character (`Figure.bond`), set and
    updated by the narrator.
  - Story: two buttons jump up to the
    player's previous message and down
    to the latest line.
  - Character: one Inventory list with
    each item's place under its name,
    and icons on what it weighs and
    lets you carry.
  - Layers replace health (`Layer`):
    the story names what keeps the
    character in the fight, harm comes
    off the outermost first, and the
    narrator can add, grow or remove
    one (`shield`, `shed`). A save from
    before keeps its health as one
    layer.
- PR 5v: `v0.6.1`. Surprise me kept
  inventing much the same adventure
  (bells, mostly): the writer had
  nothing random to start from. The app
  now draws a kind of story, a place, a
  character and a trouble (`Spark`) and
  the writer builds on them.
- PR 5w: `v0.6.2`. From the phone on
  0.6.1: an item's count stays beside
  its name (a long note pushed it under
  the row, `ItemRow`), and How it's told
  moves off the Character screen to its
  own, behind a fourth button on the
  adventure (`StyleView`).
- PR 5x: `v0.7.0`. Turn markers (item
  7 below; `Models/Mark.swift`). Each
  finished turn keeps how its review
  came out (agreed, corrected by the
  narrator, ruled by the judge for the
  narrator's or the review's changes,
  left as the narrator had it when the
  judge couldn't rule, or agreed on a
  second look), the questions asked, the
  steps refused, and the seconds spent
  waiting on the narrator and on the
  review. The Journal's "How turns
  went" row opens the Turns screen:
  the counts, the typical wait, and
  every turn, newest first, each with
  a flag for one the story got wrong
  (`Save.flagged`). Limits: turns from
  before this build have no mark; a
  step that failed before it was saved
  isn't timed; a flag is only a note
  for now, nothing reads it back to
  the narrator.
- PR 5y: #59, `v0.7.1-build17`. From
  the phone on
  0.7.0 ([Feedback](FEEDBACK.md), build
  13). The app says "story" where it
  said "adventure", and nothing on
  screen says "kit". The pickers read
  Easygoing, Reasonable, Stubborn and
  Brief, Medium, Detailed. The down
  arrow goes to the last suggestion. A
  refused tool call's note quotes what
  the narrator sent (`Refused`), and
  the Turns screen lists each note,
  for the unfinished turn too. Once a
  turn's patience is spent, the
  narrator's next answer is offered
  only `finish` (`TurnContext.last`,
  `ChatGPTLast.swift`), so the turn
  ends and its review works out what
  the words changed. The engine takes
  nothing but the turn's end from that
  answer. If it is refused too, the
  turn stops with that refusal noted,
  and isn't asked again by itself.

- PR 5z: #60, `v0.7.2-build18`. A new
  story that
  fails shows the error's code
  (`PitchProblem.failed`), and a code
  naming a usage or rate limit or a
  quota counts as the usage limit. An
  unlisted provider code still stays
  hidden, now with its answer's status
  ([Feedback](FEEDBACK.md), build 17).

- PR 6a: #61, `v0.7.3-build20`. A
  review whose
  answer can't be used no longer stops
  the turn ([Feedback](FEEDBACK.md),
  build 17): it's asked once more
  (`TurnRunner.readings`), then the
  turn is saved unreviewed
  (`Mark.Outcome.unread`, or `lapsed`
  after a correction), with a note of
  what the review sent
  (`TurnRunner+Reading.swift`). The
  Turns screen counts them as "Review
  couldn't be read".

- PR 6b: #62, `v0.7.4-build21`. ChatGPT
  fills the
  fields a change doesn't use, and a
  blank `who` got every change to the
  character's own things refused, in
  the narrator's calls and the
  review's ([Feedback](FEEDBACK.md),
  build 20). A change now reads as if
  those were left out
  (`Tools+Plain.swift`). A description
  that means a real zero weight or
  `holds` names it in a new `zero`
  field.

- PR 6c: #67, `v0.7.5-build22`. The
  Turns screen says
  who did what. Played on build 21, a
  turn read "Narrator corrected it",
  which the maintainer took to mean
  the narrator was right and the
  review wrong (2026-12-27). Each
  outcome's line now names the steps
  in order ("Review disagreed;
  narrator revised the turn; review
  agreed"), and a turn the narrator
  revised keeps what it revised
  (`Revision`: the changes, the story
  text, both, or only the summary,
  journal or roll places), shown on
  its own line, also when the judge
  settled it after. Kept on the phone
  with the turn's mark; not sent to
  ChatGPT. Turns played before 0.7.5
  have no such line.

- PR 6d: #68, `v0.7.6-build23`. Two
  things the
  maintainer found playing build 21
  (2026-12-27). The box for a typed
  turn was hard to notice: it's now a
  card two lines tall, outlined in the
  tint color (`TurnBox`). And typing a
  turn, opening the character and
  coming back left the keyboard up
  over the box, with no way to put it
  away: leaving the screen now puts
  the keyboard away (the text stays),
  and dragging the story does too.
  Not reproduced before the fix (no
  simulator in the cloud session), and
  no UI test types in the box (a tap
  on it can be lost when a runner
  stalls), so the keyboard fix is
  checked only on the phone.
  Also in 6d: stories kept coming out
  medieval and British (the
  maintainer, 2026-12-27). Nothing
  asked for that, but every example
  in the narrator's and the opening
  writer's rules was a sword-and-gold
  one, spelled the British way. The
  rules now say a story can be any
  time and place and that their
  examples are only examples
  (`ChatGPT.world`), draw the examples
  from many kinds of story (a flak
  vest, a pressure suit, dollars,
  credits, a phone, a pistol), and use
  American spelling. Money is named
  for the world; gold coins stay
  `gold`. Not played yet: whether
  stories vary more is a check on the
  phone.

- PR 6e: #69, `v0.7.7-build24`. What
  build 23 showed
  (the maintainer, 2026-12-27, with a
  recording). The keyboard still came
  back: the system gives it back, on
  the way back, to a field that was
  being typed in when another screen
  opened, and dropping the field's
  focus as the screen left came too
  late. The toolbar's four screens now
  open from buttons that put the
  keyboard away first
  (`Keyboard.dismiss`, then
  `ToolbarPage`), and any drag of the
  story puts it away (it took a drag
  down into the keyboard before).
  Still not reproduced here; a check
  on the phone. And stories still read
  British: nothing told the model
  which English to write, and a
  surprise story has no words of the
  player's to go by. The narrator and
  the opening writer are now told to
  write American English when the
  player's language is English or the
  idea doesn't show it, in the telling
  and the names of things, unless the
  player writes another kind. Not
  agreed, noted only: telling the
  model the phone's language and
  region instead, which would also
  serve other languages' surprise
  stories.

- PR 6f: #72, `v0.7.8-build25`. The
  story's two jump
  buttons did nothing (the maintainer
  on build 24, 2026-12-27). Since PR
  #59 the row to scroll to went to the
  story as an `AnyHashable`, which
  matched no row; it goes as a `Spot`
  now, scrolled to by its own number
  or text. `CampaignsTests` checks that
  up moves the story and down brings
  the suggestions above the turn box.
  The cause is read from the code and
  the history (build 13's arrows
  worked), not reproduced before the
  fix; a check on the phone.

- PR 6g: 0.7.9. The arrows on build
  25 (the maintainer, 2026-12-27:
  "working better now"), two things
  left. Up with no message of the
  player's before it now goes to the
  story's first line (the button was
  off there). Down stopped with the
  last suggestion at the screen's
  edge, short of the space under it,
  so from the very bottom it scrolled
  back up; it now goes to a mark under
  the suggestions and the footer
  (`StoryEnd`), as far as the story
  scrolls. A first try aimed the first
  and last rows at the far edge of the
  screen, which fails for a paragraph
  taller than the screen (Dot's
  review), hence the mark; the list
  asks no height of its rows so the
  mark takes no room (`thinRows`).
  `CampaignsTests` checks both, and
  `LongStoryTests` on a story whose
  first and last paragraphs are taller
  than the screen (`campaignLong`). A
  check on the phone.

- PR 7a: 0.8.0. Step 1 of
  [More game](GAME.md): strengths, and
  rolls for several at once (G15, G16,
  G20). Skills carry a number from -5
  to 10, companions have a short list
  of their own, one `roll` takes a die
  for each who tries, and the
  narrator's view of the play is added
  to every die of the turn. Each die
  gets a line in the story with its
  sum. Not uploaded: 0.7.9's arrows
  aren't checked on the phone either.
- PR 7b: 0.9.0. Step 2 of
  [More game](GAME.md): damage and
  defense (G4, G8 to G12, G24, G38, G40,
  G41, G44, G45). The narrator ends a
  turn on a blow, the Guardian (new)
  picks what meets it, and the app rolls
  both. Lasting harm (a chill, a poison)
  is rolled by the story's clock and
  shown on the character screen. When
  nothing's left, the judge rules:
  spared, or the story ends. The review
  is now called the Keeper. Not
  uploaded.
- PR 7c: 0.10.0. Step 3 of
  [More game](GAME.md): needs (G1 to G3,
  G5, G6, G23). A story opens with what
  its character must see to (hunger,
  sleep, a battery), each with its own
  words on the character screen. The app
  keeps the story's clock by the
  Keeper's minutes and wears them down;
  low, they weigh on pools and skills,
  and critical, they do harm. Pools come
  back their own way: with sleep, by the
  clock, or when the story says. After a
  season in one turn the narrator looks
  at the skills again. Not uploaded.
- PR 7d: 0.11.0. Step 4 of
  [More game](GAME.md): sheets for
  companions and foes (G13, G14, G22,
  G25). Anyone who matters has layers,
  skills and things of their own, made
  by the Keeper while the player reads,
  and a crowd shares one sheet. A turn
  is one exchange and can end on a blow
  for each person hurt: the Guardian
  answers for the player's side, the
  Keeper for their foes. A plan that
  leaves a foe no defense ends them at
  once, if the Keeper or the judge
  agrees. Not uploaded.
- PR 7e: 0.12.0. Step 5 of
  [More game](GAME.md): death and after
  (G42, G43, G46). When the character
  dies, the story waits. If the Keeper
  named a way back and the judge allowed
  it, the player can try it, as a
  companion or as the fallen, against the
  clock and at a price. Or they go on as
  someone else with a sheet, the one who
  did it included, or end the story. The
  dark bargain waits for the Joker. Not
  uploaded.
- PR 7f: 0.13.0. Step 6 of
  [More game](GAME.md): what people hide
  (G19, G21). The Keeper marks what
  can't be seen on someone, and only the
  app, the Keeper and the judge know of
  it. Going through a body, a pocket or a
  crowd is a search: the app looks,
  rolls and says what was found, or
  "nothing found". What's found is taken
  through the ledger, once. Not uploaded.
- PR 7g: 0.14.0. Step 7 of
  [More game](GAME.md): places (G17, G18,
  G26, G27). The Keeper makes each place
  with its spots, exits, hidden things
  and traps, mostly between turns, and
  keeps the unseen ones to use again. The
  app searches spots, moves the character
  and sets off traps. Not uploaded.
- PR 7h: 0.15.0. Step 8 of
  [More game](GAME.md): the Joker (G35 to
  G37, G39), and the dark bargain (G46).
  Now and then, between turns, it does one
  small thing to what nobody has seen yet.
  In trouble, the Guardian asks it for
  help, which has a price. Before a ruling
  on a life it may step in, or offer a
  darker way back. Not uploaded.
- PR 7i: 0.16.0. Step 9 of
  [More game](GAME.md): quests (G30, G31,
  G33). The Keeper makes what's going on,
  with a place, a time and what comes of
  it if nobody acts. The player takes one
  up or doesn't, and the Journal keeps
  what they know of it. Going somewhere
  takes at least as long as the way is.
  Not uploaded.
- PR 7j: 0.17.0. Step 10 of
  [More game](GAME.md), the last: times of
  peace (G32, G48). Games with whoever is
  there. What each puts in is said first,
  the app draws where luck decides, and
  what's won changes hands on the sheets.
  Uploaded as `v0.17.0-build26`.
- PR 7k: 0.18.0. The feedback on
  [build 26](FEEDBACK.md): things left in
  a place stay there and are listed on the
  character's screen, a place is never a
  companion, the load is a ring with new
  item rows, the keyboard keeps the
  story's end in view, the story is plain
  text, what runs out says how long it
  lasts, and the Turns screen counts the
  tries that stopped and shares a report.
  Uploaded 2027-01-02 as
  `v0.18.0-build27`; its
  [feedback](FEEDBACK.md) is agreed:
  0.18.1, then 0.19.0.
- PR 7l: 0.18.1. Turns to rely on, from
  [build 27](FEEDBACK.md): a turn goes on
  when its screen closes and tries again
  by itself, two stories can play at once,
  what's typed is kept for each, the
  narrator is asked for four ideas every
  turn, what's paid is paid once, and
  only what's called a trap is one.
- PR 7m: 0.19.0. How it looks, from
  [build 27](FEEDBACK.md): rename a story,
  see what it was written from, layers and
  pools as bars, skills on the character
  screen, the toolbar on every story
  screen, rolls as cards, a line for a foe
  who falls, and arrows to pick up again.

### Next (proposed order)

The maintainer's feedback on build 10
(2026-12-20) is kept point by point in
[Feedback](FEEDBACK.md), with the order
agreed for it: cleanup (PR 5j), a check
on the starting kit, story memory (a log
of who and what you met, and a running
summary), companions' inventory, a
character tab with item details (with
growth), then pictures. Items 6 to 8
below wait behind it.

On 2026-12-19 the maintainer decided
that live ChatGPT turns come first
("without that the app is worthless"),
and that they're the only tester,
indefinitely. Outside testers and the
App Store (PRs 7–8) are out of scope for
now. A solo, private TestFlight build
signed in with ChatGPT is the only way
to test live turns end to end on an
iPhone: fixtures check the turn logic in
CI but can't replace it. Plan-use
eligibility for that exact setup is
still unconfirmed (decision 2). The
order below is a proposal; the
maintainer settles it.

1. **Live turns on the phone:** on
   2026-12-19 the maintainer played live
   turns on build 8 and reported "Seems
   to be working fine". Not confirmed
   yet: closing and reopening a real
   multi-roll turn partway (the rest of
   PR 5's "Done when"), and how often a
   review disagrees. What goes wrong
   becomes fixes.
2. **ChatGPT correction:** on
   TestFlight as build 9. Play turns
   where the review disagrees and see
   whether the correction settles them.
3. **Held items and coins:** merged as
   PR 5g (`v0.5.6`), decided 2026-12-19:
   items get a place from the story
   (held, equipped, sheathed, balanced
   on a head), inferred rather than
   dictated, and gold is an ordinary
   item; what a seller takes depends on
   the story.
4. **Settle disputes quietly:**
   PR 5h (`v0.5.7`, merged), decided
   2026-12-19: a disputed turn breaks
   immersion, so the player never has to
   act on one. After a failed correction,
   a third ChatGPT call, the judge, sees
   the story text and both readings and
   picks one. If the ledger refuses the
   pick, the narrator's changes stand.
   Roll costs stay either way.
5. **Adventures from a pitch:**
   PR 5i (`v0.5.8`, build 10), decided
   2026-12-19: the player pitches an
   idea and ChatGPT writes the opening:
   character, scene and a thorough,
   lived-in kit with places, like the
   MCP server's `campaign_create`.
6. **Growth:** PR 5n (`v0.5.13`),
   decided 2026-12-20. A capacity that
   grows as the character does, so they
   can do more each day; not every
   character needs it. Built as pools
   the story names (mana, stamina),
   which abilities draw on, rest
   restores and the narrator makes
   larger when the story earns it.
   Growth that spans stories: dropped
   (the maintainer, 2026-12-27: not
   needed). Each story keeps its own.
7. **Turn markers** (in place of
   replaying playtest turns, decided
   2026-12-24; built in PR 5x,
   `v0.7.0`): each saved turn keeps
   how its review went: whether the
   review disagreed, whether the
   narrator's correction settled it,
   the judge ruled, the judge couldn't
   rule (the narrator's changes stand)
   or the review agreed on a second
   look, the questions asked,
   the steps the app refused, and how
   long narration and review took. The
   journal sums them up (so many of so
   many turns corrected), and the
   player can flag a turn the story got
   wrong, which is the only way a miss
   shows: one both the narrator and the
   review let through. It measures real
   play at no extra plan usage. Not
   covered: comparing no reviewer or a
   second model (see
   [Inventory and turns](INVENTORY.md)).
8. **PR 6, local data controls:**
   deferred (the maintainer,
   2026-12-27) until an outside pilot
   or the App Store is back in scope.
   With one tester and saves that may
   still break before 1.0, export and
   import aren't needed yet. Until
   then a lost phone's stories rest on
   the phone's ordinary backups, if
   they're on: the app does no backup
   of its own, no restore of its
   stories has been tried, and a save
   restored into a later pre-1.0 build
   may not open.

### Decide before PR 5

PR 5 needs two separate answers: the
maintainer's go-ahead, and the provider's
own eligibility rules.

1. **Which provider, and go ahead?**
   Decided 2026-12-14: Sign in with
   ChatGPT (Claude doesn't work for this
   app).
   [The plan](PLAN.md) proposes the ChatGPT
   plan-use spike (Sign in with ChatGPT,
   on-device tool calls). The alternatives
   are native Claude through API
   credentials, or a user's own key. The
   first session on PR 5 asks this.
2. **Is this exact build eligible?**
   - [ ] Confirm the OSS plan-use route
     covers OVLS's internal TestFlight
     and public iOS distribution.

   The repo is public and MIT-licensed
   (verified 2026-12-26 PT). The preview
   supports open-source local apps, not
   an automatic commercial partnership.
   See [PLAN.md](PLAN.md) for the dated
   evidence: Snipo uses the same native
   architecture and is on the App Store;
   BuildMe also uses a ChatGPT plan.
   No public record established their
   separate provider approval status.
   The provider's native sign-in docs
   do not settle OSS plan-use release
   eligibility. Recheck the docs and
   follow the iOS forum question linked
   in PLAN.md before an external pilot.
   The interest form is for commercial
   partners, not the OSS path.
   0.5.3 removed the switch: signed in,
   ChatGPT plays every turn.
   The intended live test path remains
   the maintainer's solo TestFlight
   (decided 2026-12-19). A successful
   sign-in and turn prove functionality,
   not distribution permission. Keep
   the external pilot and App Store
   gated; no launch date or provider
   approval is promised.
3. **Split PR 5 (recommended).** PR 5a
   builds what needs no provider:
   streaming narration, each roll shown as
   it happens, and the model's dice and
   inventory tool loop, all against a
   scripted streaming narrator. It doesn't
   wait on 1 or 2. PR 5b adds the chosen
   provider's adapter behind the switch,
   then the live turn on an iPhone once 2
   is settled.

The engine is ready for a live narrator:
`Narrator.next` returns one step at a time
(roll, stage changes, finish), and
`reconcile` gets the reviewer's changes and
evidence. Since 5a, a model streams each
answer through `ModelNarrator`
(`NarratorModel`): its words show as they
come and are saved with its step, and its
first call to `roll`, `change` or `finish`
(`Models/Tools.swift`) is the step. 5b's
adapter, `ChatGPTModel`, conforms to
`NarratorModel`: one streamed, unstored
Responses request per answer
(`Models/ChatGPT.swift`), over a
`Transport` that tests fake. It reads its
token from `ChatGPTAccess`. 5c's
`ChatGPTAccount` is that access: it signs
in (`SignIn`, `Loopback`), keeps the
tokens in the Keychain (`Credentials`),
refreshes them and signs out. Signed out,
every live turn fails as signed out.
5e's `ChatGPTReviewer`
(`Models/ChatGPTReviewer.swift`) reviews
each finished turn over the same route
(`ChatGPT.send`). 5f's `ModelNarrator`
`reconcile` asks its model to correct
(`NarratorModel.correct`):
`ChatGPTModel` asks ChatGPT once
(`Models/ChatGPTCorrection.swift`); the
scripted sample keeps the turn.

### More game (agreed; all 10 steps built)

The maintainer, playing build 25
(2026-12-27, in their words in
[Feedback](FEEDBACK.md)): inventory with
the narrator and the review is the
selling point and works; the story
"needs more 'game'", subtle, and not
turn-based combat with initiative and
spell slots. Talked through 2026-12-28
and 29: hunger and rest, damage and
defense, fights in exchanges, hidden
things, quests, and new roles beside
the narrator (the Keeper, the Guardian,
the Joker). The decisions, how each is
meant to work and the order of pull
requests are in
[More game: the plan](GAME.md). Step 1,
strengths and rolls for several at once
(0.8.0), step 2, damage and defense
(0.9.0), step 3, needs (0.10.0), step 4,
sheets for companions and foes (0.11.0),
step 5, death and after (0.12.0), step 6,
what people hide (0.13.0), step 7, places
(0.14.0), step 8, the Joker (0.15.0),
step 9, quests (0.16.0), and step 10,
times of peace (0.17.0), are built and not
played yet. The maintainer
(2026-12-31) wants every step built
before playing any, one pull request at
a time, then one playtest of it all
(G47): that comes next, and no TestFlight
build until asked for.

### Faster turns (to try)

From the phone on build 20
([Feedback](FEEDBACK.md)): a turn "is
quite slow". Nothing here is built or
measured. First play a few turns on
0.7.4, where a turn's refused requests
are gone, and read "Typical wait" and
"Typical review" on the Turns screen:
that is the number to beat. Then, in
the order they look worth trying:

1. **Lower reasoning effort.** No
   request sets one, so each model
   thinks as long as its default.
   Asking for low effort is likely the
   largest saving. Unknown: which of
   the plan's models take the setting,
   and what a model that doesn't
   answers. Cost: weaker rulings on
   hard turns. Try it on the review
   first, where a wrong reading is
   caught by the correction and the
   judge.
2. **A faster model for the review.**
   The review, the correction's
   re-review and the judge only read a
   finished turn; they could use the
   quickest listed model while the
   narrator keeps the picked one.
   Unknown: which listed model is
   quickest, and how to tell from the
   model list. Cost: more reviews that
   disagree wrongly, each costing a
   correction request.
3. **Show the story before the review
   ends.** The player reads while the
   review runs, so the wait feels
   shorter though it isn't. Cost: a
   correction can change text already
   read, and suggestions must wait for
   the review anyway.
4. **One request for an easy turn.** A
   turn with no roll and no changes
   has nothing for the review to
   check against. Skipping its review
   saves a request, but the review is
   what catches a change the narrator
   told and never staged (the spent
   coin with no `use`), which is
   exactly such a turn. Likely not
   worth it.

The same wait covers "Surprise me" and
Begin: one request writes the opening.
Only 1 applies there.

### Open notes

- **Idea, not agreed:** keep what each
  side read on a disputed turn (the
  narrator's changes and the
  review's), and show both on the
  Turns screen. Offered 2026-12-27
  with 0.7.5; the maintainer hasn't
  asked for it. It grows what each
  turn stores.

- **Check on build 21 (0.7.4), not yet
  played:** tests use the calls build
  20 showed, not a live answer.
  - [x] A turn that uses or moves an
    item: no "Refused" note in 12
    turns on build 25 (2026-12-27),
    taking, eating, dropping and
    leaving things; the review agreed
    or the narrator revised.
  - [ ] What ChatGPT puts in `zero`.
    It fills unused fields, sometimes
    with a likely value, not a blank.
    If it fills `zero` with `weight`,
    `holds` or `both` on a plain
    `describe`, that item's number is
    set to 0 by mistake: the Items
    screen would show it. Then the
    field needs another shape.
  - [x] Played 2 turns (2026-12-27):
    eating a cake twice left none, as
    it should; no "Refused" note; turn
    1 agreed, turn 2 was revised by
    the narrator. Waits 19 and 29
    seconds.
  - [x] On 0.7.5 or later, a turn the
    review disagrees with: on build 25
    the Turns screen read "Review
    disagreed; narrator revised the
    turn; review agreed" with
    "Narrator revised the changes and
    the story text" under it, on 3 of
    12 turns.
  - [x] Build 23 (0.7.6), 2026-12-27:
    the turn box is "good enough for
    now". The first surprise story was
    set on a terraformed moon (not
    medieval) but still British: "mum",
    "custard-coloured", "spanner",
    "trousers" in the kit. The keyboard
    still came back over the box
    (recording): see PR 6e.
  - [ ] On 0.7.7: a few new adventures
    from open ideas, and Surprise me:
    American spelling and words in the
    story and the kit?
  - [ ] On 0.7.7: type a turn, open
    the character, come back: the
    keyboard is down, the text still
    in the box. Drag the story with
    the keyboard up: it goes away.
  - [x] On 0.7.8 (build 25): the arrows
    work; two things left, see PR 6g.
  - [x] On 0.7.9: up with no message
    before goes to the story's first
    line; down from the very bottom
    moves nothing; the story's rows
    look as tall as before. "Arrows are
    working correctly!" (build 26). With
    the keyboard, see
    [feedback](FEEDBACK.md), build 26.
  - [ ] On 0.8.0: a new adventure's
    skills have numbers that fit; a
    roll's line adds up and names the
    right skill; a companion who joins
    gets a few skills; something
    several people try gives each a
    line; a clever idea earns more than
    a plain one, however short; and a
    turn takes no longer than before
    (19 seconds typical on build 25).
  - [ ] On 0.9.0: danger shows a turn
    before it lands; a blow's line adds
    up and names a layer that makes
    sense; a clever defense helps; a
    chill or a poison shows on the
    character screen, wears with time
    and ends as it says; death is rare
    and feels earned; and "How turns
    went" shows what the Guardian and
    the judge add to the wait.
  - [ ] On 0.10.0 (a new adventure: old
    ones have no needs): the character
    has needs that fit, with words in
    the story's voice; they wear down at
    a sensible pace and a meal or a
    night's sleep meets them; the
    narrator nudges without nagging; a
    low one shows on the Skills screen
    and in a roll; pools come back as
    they say; the narrator's hours agree
    with the time played; and turns
    aren't corrected more often over
    meals and rest.
  - [ ] On 0.11.0: a companion's layers
    show on the character screen soon
    after they join; a foe's layers,
    skills and things fit who they are; a
    fight is over in a few exchanges and
    each hurt person has a line that adds
    up; a crowd thins as it's hurt; a
    clever plan ends a foe at once, and a
    weak one doesn't; foes flee or yield;
    and a turn in a fight doesn't take
    much longer than others ("How turns
    went").
  - [ ] On 0.12.0, when a character dies:
    the choices fit the story and are
    clear; a way back is rare, hard and
    fits the world; the narrator doesn't
    hand it over, says how time goes, and
    brings them back only once it's done;
    going on as a companion or a foe
    reads as them, not as the one who
    died; and deaths stay rare.
  - [ ] On 0.13.0: going through a body or
    a pocket rolls and says what turned
    up; the story doesn't hint at what
    wasn't found, or make up a key or a
    weapon; what's found can be taken
    once; what people hide fits them; and
    a search of someone new doesn't take
    much longer.
  - [ ] On 0.14.0: places feel made for
    the story and stay as they were on the
    way back; searching a spot and looking
    round pay without giving things away;
    traps are fair and rare; going
    somewhere new isn't slow; the story
    moves the character with "Now at:";
    and what the extra requests between
    turns take of the plan's usage.
  - [ ] On 0.15.0: what the Joker does is
    fun, fits the story and isn't
    explained; it comes up often enough to
    notice and not so often that it
    meddles; help has a catch and can be
    missed; nothing hidden is given away;
    and a dark bargain feels like one.
  - [ ] On 0.16.0: quests fit the story
    and come up without being pushed; the
    Journal says only what the character
    knows; with none the story stays calm;
    what happens at its time finds them or
    goes on without them, and the news of
    it arrives; ways take as long as they
    should; and turns still feel quick
    with the extra request.
  - [ ] On 0.17.0: games come up when it's
    quiet and aren't pushed; the stake is
    said first; a riddle's answer stays
    what it was, and a right guess in
    other words counts; what's won is on
    the sheet once, not twice; people stop
    in their own way; and a friend's bond
    in the Journal grows.
  - [ ] On 0.18.0: with the story at its
    bottom, opening the keyboard keeps the
    suggestions in view; a thing left at
    home is listed on the character's
    screen, and is there on going back; no
    place or spot shows up as a companion;
    no asterisks in the story; a thing
    that runs out says how long it lasts
    from the start; working on a weakness
    raises it; and a report shares from
    the Turns screen.
  - [ ] On 0.18.1: a turn goes on with the
    story closed, with another story
    played, and for a while with the app
    away; left away longer, it finishes on
    return; with Wi-Fi turned off mid-turn
    it says it's trying again; text typed
    in two stories stays in each; as many
    ideas as Settings asks for, every
    turn; and money paid isn't on the
    payer too.
  - [x] "Typical wait" and "Typical
    review": 19 and 4 seconds over 12
    turns on build 25 (2026-12-27). A
    turn the narrator revised waited
    39 to 62 seconds, an agreed one 13
    to 26. The review is quick; the
    wait is the narrator, and a
    revision about triples it.
  - [ ] Which code a used-up five-hour
    window sends (shown under the
    message since 0.7.2; still not
    seen).
- **Open decisions** (the maintainer's;
  nothing is built):
  - [ ] Which of "Faster turns (to
    try)" to build first. The timings
    above change the suggestion: the
    review takes 4 seconds, so there
    is little to save there. Suggested
    now: lower reasoning effort on the
    narrator, and look at why 3 of 12
    turns needed a revision, as each
    one triples the wait.
  - [ ] Leaving while a story begins
    ([Feedback](FEEDBACK.md), build 13,
    item 6): ask iOS for background
    time and write again on return?
    Suggested: yes, a lost opening
    costs a full wait.

- **Possible template fix (not filed):**
  on Gastly92/ios-template#48, the
  simulator refused the first UI test's
  launch ("is installing or uninstalling,
  and cannot be launched"), then XCTest
  failed with "Failed to get launch
  progress". Like the stalls #47 and #48
  retry, it happens before any test runs
  and isn't the app's fault, so it could
  join `launch-stall.py`'s retry cases.
  That's a template PR, then a release.

## PR 0: Prepare existing docs for iOS CI

**Scope:** Rewrap existing Markdown to the
template's 45-character line convention
without changing words or meaning. Check all
tracked files covered by the upstream
checker, including YAML and scripts; make
formatting-only fixes if flagged and verify
workflow semantics. All three release
docs already follow the rule. Keep this
separate from the import.

**Done when:** The pinned template checker
passes on the existing repo. No iOS setup or
changes to Worker deployment.

## PR 1: Install the shell via TestFlight

**Depends on:** 0.

**Scope:** Pin an iOS template release.
Import the original template in its own
commit using `git archive`, then adapt it in
a separate commit. Inventory colliding paths
before applying it; never replace the Worker
or ship the unreconciled import. Merge iOS
guidance into one `AGENTS.md`, keep the
single `CLAUDE.md` import and canonical
`REVIEWING.md`. Preserve README's MCP setup
and add the iOS entry point; combine ignore
rules, keep existing docs and add
app-specific docs without overwrites. Retain
the Linux `Test` workflow alongside iOS CI.
Keep the Node package, tests, Worker and D1
configuration, and existing deploy
integration intact. Run `setup-app.sh` and
resume at step 3 of the new-app guide. Set
app identity, minimum iOS version, signing
and internal TestFlight. Keep signing
separate from backend deploys.

**Done when:** A maintainer can start the
workflow, install an internal build, and open
the shell from an iPhone. Record the build
and CI run. No keys or service endpoints
embedded.

## PR 2: Play and resume a scripted sample

**Depends on:** 1.

**Scope:** Local save store, campaign
picker, turn UI, character and inventory
views, dice history and recap. Use a fake
narrator. Cover offline and save errors.
No server or account.

**Done when:** In airplane mode, play a
sample turn, quit, and reopen to the same
sheet and recap. Automate that flow in CI
and verify VoiceOver and larger text on
iPhone.

## PR 3: Add a local turn and ledger engine

**Depends on:** 2.

**Scope:** Typed inventory operations,
atomic turn commits, stable action IDs,
revision checks, durable roll recording
before display, and pending turn recovery.
Support repeated model-tool exchanges
within one turn with a scripted narrator.
The player always types a free-form turn;
a setting shows none or up to four
suggested actions, a tap filling the box.

**Done when:** The sneak-then-shoot
fixture can branch on the first roll.
A miss after firing spends one arrow;
being stopped before firing spends none.
Reject negative gold, remove empty stacks,
and test duplicate calls and interrupted
turns. Run all checks with fixtures.

## PR 4: Check the narrator's inventory

**Depends on:** 3.

**Scope:** Implement the read-only reviewer
contract using scripted reviewers first.
Include turns with no inventory call.
Compare effects before saving, preserve
rolls, retry reconciliation once, and ask
the player when evidence is ambiguous.
See [Inventory and turns](INVENTORY.md).
From TestFlight feedback: a bigger turn
box that grows as the player types, and
a tap on a suggestion plays it, with
touch and hold to edit it first.

**Done when:** Tests catch a narrated
spend with no tool call, a wrong or extra
change, and disagreement after retry.
Restarting a pending turn never spends
twice or rolls again. On reviewer failure
the player can retry or resume later.
Discard only before a roll is recorded.
The last committed save stays visible.

## PR 5: Prove one live turn on TestFlight

**Depends on:** 3–4 and provider approval.

**Scope:** Add a direct provider adapter
behind a feature switch, starting with
the official ChatGPT plan-use spike. The
model reads free-form turns and suggests
up to four next actions. It rolls through
the app's dice tool mid-response, as the
MCP server does today; the narration
streams in and each roll shows as it
happens, so the story never stalls.
Test a same-model fresh review call,
consent, usage, and failure recovery.
Keep the scripted app available.

**Done when:** Use an iPhone to finish
and reopen a real multi-roll turn.
Verify allowed distribution separately
from whether the internal spike works.
Measure misses, false alarms and latency
in play with turn markers (item 7 under
Next), not by replaying turns.
Don't promise a second provider before
there's evidence it helps and it's allowed.

## PR 6: Add local data controls

**Depends on:** 2–3; can overlap 4–5.
Deferred 2026-12-27 (see item 8 under
Next): it comes back with PR 7.

**Scope:** Export and import a versioned
campaign, local delete, narrator
disconnect, visible receipts and recovery
help. Validate imports before writing
and don't silently overwrite a save.

**Done when:** Export and restore a
fixture on iPhone without a narrator or
backend. Disconnect leaves saves intact.
Deletion and interrupted import do not
affect other campaigns.

## PR 7: Run a small external pilot

**Depends on:** 5–6 and confirmed
provider eligibility for distribution
(decision 2 above).

**Scope:** TestFlight instructions,
privacy disclosure for narration and
review, cost and usage notes, support,
and rollout controls. The maintainer
handles beta review and invitations.

**Done when:** A tester can install,
finish a live turn, understand an
inventory change and recover a save.
Record remaining accuracy, accessibility,
latency, and usage issues. If provider
eligibility is unresolved, stay internal.

## PR 8: Prepare App Store submission

**Depends on:** 7 and pilot fixes.

**Scope:** Metadata, screenshots, age
rating, content rights, privacy answers,
a playable signed-out reviewer sample,
plan usage disclosures and release
checklist. Verify current platform and
provider requirements before the maintainer
submits. No automatic publication.

**Done when:** The maintainer can submit
from an iPhone. App Review can evaluate
the supported flow without the owner's
credentials or personal campaigns.

## Deferred hosted work

- **Public Claude MCP:** Only if requested,
  prove per-user auth, staging isolation
  and the Safari setup and iOS play loop.
  The personal deployment stays separate.
- **Shared saves:** Build only if players
  need cross-device or cross-client resume.
  Define ownership, conflict resolution
  and migration first. Compare authenticated
  Cloudflare and Azure on synthetic data.
  No cloud dependency for native v1.
- **Azure template:** Extract only after
  two apps really share a staging and
  deploy pattern. Reuse workflow and
  modules, not credentials or data.
