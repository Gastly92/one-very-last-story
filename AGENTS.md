# AGENTS.md

Shared instructions for every agent in
this repo (Codex and Claude); `CLAUDE.md`
imports them for Claude. Notes that name
Claude Code's tools mean: use your own
equivalent.

For any pull request work, follow
[REVIEWING.md](REVIEWING.md):
@REVIEWING.md
When authoring a pull request, follow
[WORKFLOW.md](WORKFLOW.md):
@WORKFLOW.md
For local time and notifications, follow
[PREFERENCES.md](PREFERENCES.md):
@PREFERENCES.md
For decisions and session handoffs, follow
[CONTINUITY.md](CONTINUITY.md):
@CONTINUITY.md
All four are identical copies of the
masters in `Gastly92/agent-city`. Change
them there first, then copy every master
to every repo.

This repo holds two things:
- The One Very Last Story MCP server:
  TypeScript on Cloudflare Workers with
  D1 (`src/`, `test/`, `migrations/`).
  Read the [README](README.md) for the
  tool contract, project layout, and
  deployment notes.
- One Very Last Story: a SwiftUI iPhone app,
  set up for developing entirely from an
  iPhone with Claude Code and the GitHub
  app, never a desktop or Mac. Everything
  that needs a Mac (building, testing,
  signing, uploading) runs in CI.

The plan for the app is in
[docs/PLAN.md](docs/PLAN.md) and
[docs/ROADMAP.md](docs/ROADMAP.md).

## This app
- What it is: a native iPhone app for
  solo tabletop adventures with an AI
  game master. Saves, dice and the
  inventory ledger live on the phone
  (see
  [docs/INVENTORY.md](docs/INVENTORY.md)).
  ChatGPT plays and reviews each turn
  once the player signs in with ChatGPT
  under Settings
  (`Models/Narrators.swift`); signed out,
  an adventure asks them to sign in. The
  scripted sample (`Models/Sample.swift`)
  plays only in UI and snapshot tests.
  Where the work stands and what's next:
  [docs/ROADMAP.md](docs/ROADMAP.md).
- Bundle ID
  `com.gastly92.oneverylaststory`.

## Pull requests
- Branch from current `main`. Each agent
  uses its own branch prefix (Claude:
  `claude/`, Codex: `codex/`) and opens a
  scoped PR against `main`. Push only to
  your own branch.
- Check the current head before pushing:
  CI can commit snapshots to a PR branch,
  so fetch the branch head first. Do not
  overwrite another agent's work.
- The maintainer does every merge.
- After each push, check CI on the new
  head directly: a green run sends no
  notice. A failed run's log names the
  failing step.
- Check a PR's reviews directly too, and
  list every inline comment of each
  review: PR activity notices have missed
  reviews before. Answer each finding in
  its own thread, naming the fixing
  commit; only the reviewer resolves it
  (see REVIEWING.md).
- This guide is shared. Change it here
  rather than duplicating it in
  `CLAUDE.md`.

## MCP server (Worker)
Use Node.js 22, matching GitHub Actions.
The `MCP Test` workflow covers the
Worker; the iOS workflows below cover
the app. `CI Gate` doesn't include its
`MCP Test` job, so the `main` ruleset
requires `MCP Test` as well.
Worker-only PRs still run the iOS jobs:
the template's change filter skips only
docs (`*.md`, `docs/`, `site/`).

### Checks

```sh
npm ci
npm run typecheck
npm run check
npm test
```

The `MCP Test` workflow runs on PRs and
on pushes to `main`. It installs
dependencies and runs type checking,
Biome and Vitest on Linux. Read the
failing job before blaming a change. Say
which checks ran and which didn't.

`npm run check` runs Biome on `src` and
`test`. Run `npm run format` to fix
formatting. Lint warnings don't fail it.

Storage tests use Miniflare's local D1.
`test/storage.test.ts` creates the schema
from `SCHEMA_STATEMENTS`; it does not run
`migrations/`. Add a new numbered SQL
migration for any schema change and
update that fixture in the same PR,
including relevant indexes.

### Preserve the game contract

- Tool descriptions are part of the
  play experience. Don't shorten or
  rewrite them unless changing that
  behavior is the point of the PR.
- Keep patch updates atomic and return
  the resulting state. Use tests for
  changes to patches, persistence,
  tool calls, or dice behavior.
- Keep runtime, auth, migrations, and
  deploy changes out of docs-only PRs.

### Production boundaries

The deployed Worker and D1 contain live
campaign state. Use the local test
database, not a live MCP endpoint, for
verification. Do not run `npm run deploy`,
apply remote D1 migrations, or read or
write live campaigns without the
maintainer's authorization. Cloudflare
deploys from `main`; don't merge as a
shortcut to test. Never commit secrets,
live campaign state, or connector URLs.

## Building
- This container is Linux: nothing
  Swift/Xcode builds locally. CI is the
  compiler.
- CI is shared. `ios-build.yml` and
  `record-snapshots.yml` call the template's
  `app-ci.yml`, `testflight.yml` its
  `app-upload.yml`, `pages.yml` its
  `app-pages.yml` and `snapshot-status.yml`
  its `app-status.yml`, all pinned to one
  release of `Gastly92/ios-template`, and run
  its scripts at that release from `.ci`. The
  pin is whatever `ios-build.yml` says
  (`app-ci.yml@v...`): read it there, as a
  version written in a doc goes stale. A CI
  or script fix is made in the template and
  reaches here as a Dependabot PR moving
  every pin to the new release: check its CI
  and the release notes; the maintainer
  merges.
- How that CI works is the template's to
  explain, at the release pinned, not this
  file's: the jobs and test sessions, what a
  docs-only PR or push skips, when a run
  reuses an earlier one, which stalls get a
  second try, how images are recorded and
  what holds a merge. Read its `AGENTS.md`
  ("Building") and `docs/` at that release,
  `docs/CI-REUSE.md` above all. After running
  `.github/setup-ci.sh`:

  ```sh
  git -C .ci show HEAD:AGENTS.md
  git -C .ci show HEAD:docs/CI-REUSE.md
  ```

  or open the tag on GitHub. Template docs
  copied into this repo's `docs/` when the
  app was made (`NEW-APP.md`,
  `SNAPSHOT-APP.md`, `IOS-UPDATES.md`,
  `ICLOUD.md`) are setup guides from that
  day; where they differ from the pin, the
  pin is right. A green check alone doesn't
  say a build was tested: read the run's
  summary, and report reuse as WORKFLOW.md
  says.
- This app's settings, the same in
  `ios-build.yml` and `record-snapshots.yml`:
  `ui-tests: SettingsTests` and
  `compiled-strings: true`; `parallel` is
  off, so one Mac runs every session.
  `CI Gate` (`gate.sh`, a job of
  `ios-build.yml` itself) is the iOS
  pass/fail check, not the whole PR's: it
  needs only the shared iOS jobs (`Checks`),
  and the Worker's `MCP Test` job
  (`test.yml`) is separate; a job added there
  goes in the gate's `needs`. The `main`
  ruleset requires `CI Gate`, `Snapshots` and
  `MCP Test`, so keep all three names.
- Tests: `OneVeryLastStoryTests/` (unit tests
  for logic in `OneVeryLastStory/Models/`)
  and `OneVeryLastStoryUITests/` (XCTest UI
  tests that launch the app and check the
  screen). Both run in the scheme's test
  action.
- Screens: every full screen is a view in
  `OneVeryLastStory/Views/Screens/` (one per
  file; pieces of screens go in
  `Views/Components/`). Each screen and
  screen state has a case in `ScreenID`
  (`OneVeryLastStory/Support/`, also compiled
  into the UI tests) and is shown by
  `OneVeryLastStory/Views/ScreenHost.swift`,
  which UI tests open directly with
  `-showScreen <id>`. CI's `Screen list`
  check fails if a screen in
  `Views/Screens/` isn't in `ScreenHost`.
  `Build & Test`'s `Screen
  list gate` (`unpictured.sh`) fails on view
  code no ScreenID draws (from the
  localization shard's coverage), so every
  state gets a snapshot. Lines that are never
  drawn (what a tap does, a sheet's contents)
  go in `.github/unpictured.txt` with why.
- Keyboard: a screen with a text box
  puts the keyboard away before it opens
  another screen (`Keyboard.dismiss()` in
  `Support/`), as `CampaignView`'s toolbar
  does (`open`): a box still typed in
  gets the keyboard back on the way back,
  over what's pinned at the bottom. A new
  toolbar screen there is a `ToolbarPage`
  case, not a `NavigationLink`. No UI
  test types in the box, so check on the
  phone.
- The rules sent to the model
  (`Models/ChatGPT*.swift`) lean on no one
  kind of story: draw examples from many
  (fantasy, history, today, the future),
  spell them the American way, and keep
  what they say of the story's world and
  English (`ChatGPT.world`, and the
  opening writer's own) when editing
  them. With only swords and gold in the
  examples, every story came out
  medieval.
- Accessibility: use system colors and
  text styles (or `@ScaledMetric` for big
  custom sizes) so text scales and both
  light and dark mode work; the
  `fixed_font_size` lint rule flags fixed
  sizes. Large text snapshots show every
  screen scaled. Check on the phone too
  before a release.
- All user-facing text must be
  translatable:
  - In views, pass literals to `Text`,
    `Label`, `Button`, etc. Helper
    parameters that reach `Text` are
    `LocalizedStringKey`, not `String`.
    Never join text with `+` (one literal,
    or a `"""` literal with `\` line
    breaks).
  - Text built in `Models/` or `Support/`
    uses `String(localized:)`, as whole
    sentences (no gluing words together).
    A SwiftLint rule flags plain sentences
    there.
  - Words that change with a number ("1 day"
    / "2 days") get plural forms in
    `OneVeryLastStory/Localizable.xcstrings`;
    edit its JSON by hand (no Xcode here).
  - CI's `String catalog` check
    (`check-strings.py`) fails on catalog
    keys no Swift string uses any more
    (delete them with the code), and on
    keys missing a translation into any
    language the catalog has. With the
    `compiled-strings` setting, the build
    also fails on a string the compiler
    found that the catalog lacks
    (`compiled-strings.py`).
  - `LocalizationTests` runs every
    `ScreenID` in a pseudo-language that
    brackets translatable text, and fails
    on unbracketed text
    (`LocalizationCheck`; tell it which
    system text to let through).
- SwiftLint runs in CI with `--strict`
  (warnings fail). Config:
  `.swiftlint.yml`. Every opt-in rule is
  on; the few turned off each say why
  there. When two rules disagree, keep the
  one that makes code shorter. No
  `swiftlint:disable` comments in code:
  fix the cause (a flagged line usually
  has a cleaner form), or turn the rule
  off in `.swiftlint.yml` with a reason.
  Run `.github/scripts/swiftlint.sh`
  before pushing Swift changes: CI's
  `SwiftLint` check runs the same script, in
  Docker with the version the template
  pins (the session start hook prepares
  it).
- Lines max 45 chars, so a diff line fits
  a phone in portrait without wrapping.
  This covers docs, YAML and scripts too:
  CI's `Line length` check runs
  `check-lines.py` (it skips URLs, single
  unbreakable words, Markdown tables and
  code blocks, and `uses:` lines). It
  reads only files git tracks, so `git
  add` new files before running it.
  Indent with 2 spaces. To fit:
  - Prefer short, clear names; a long line
    often means a name could be shorter.
  - Pull deeply nested view code into a
    small helper view or property, but
    only where nesting is what pushes lines
    over.
  - Use the helpers: `.testID(_:)`,
    `.fullWidth(_:)`, `.wrapsText()`
    (`Views/Components/ViewHelpers.swift`);
    in UI tests `App.show`, `App.start`,
    `app.text/button/bar(_:)`,
    `app.menuItem(_:on:ifTapped:)`
    (long-press; see below),
    `element.appears()`.
  - Long text uses a `"""` literal with
    `\` line breaks (one key, still one
    sentence).
  - Otherwise wrap: one argument per line
    is fine.
- Wrapped Swift lines go in one level (2
  spaces), never aligned by hand:
  SwiftLint's `indentation_width` rule
  checks it.
- Compiler warnings are errors, and every
  target builds in Swift 6 language mode,
  so data races are compile errors. The
  `unchecked_concurrency` lint rule bans
  the ways around that check
  (`@unchecked Sendable`,
  `nonisolated(unsafe)`,
  `@preconcurrency`). A handler for
  notifications Apple posts from
  background threads (Core Data,
  CloudKit) is `@Sendable` and hops to
  the main actor itself (`Task {
  @MainActor in … }`): a main-actor
  handler compiles but crashes when the
  post comes from another thread.
- Coverage gate (`coverage.sh`): every line
  of the app must run in tests (unit,
  snapshot and UI tests all count); the
  log names each untested function. Keep
  decisions out of views: put them in
  `Models/` or `Support/` and unit test
  them. Pass in outside pieces (store,
  clock, notifications) so tests can fake
  them. For an Apple class tests can't
  fake (e.g. `CKContainer`), declare a
  protocol with only the methods used,
  conform the class in an empty extension
  (`extension CKContainer: Cloud {}`), and
  pass fakes in tests. An Apple object
  tests can't make (e.g. a CloudKit
  event): read its fields by key-value
  coding, so a test can post an
  `NSObject` with the same `@objc`
  properties. Every button and branch in
  a view needs a UI test or snapshot that
  reaches it; code nothing can reach gets
  deleted. A view using Swift's automatic
  initializer shows its private property
  defaults as untested; give it an
  explicit `init`.
- UI tests launch the app with `App.start`,
  which passes `-uiTesting`; the app then
  turns off UIKit animations, so a long-press
  never lands on a screen still sliding in
  (it turns into a tap). No retries or longer
  waits in UI tests, with one exception: CI's
  free runners (3 cores, no GPU) stall now
  and then, and a long-press held during a
  stall reaches the app as a tap. `menuItem`
  presses again only on that sign (menu
  missing and the tap's own screen open,
  given by `ifTapped`, e.g.
  `app.pushed(title)`), after closing it, up
  to twice, and logs "Long-press read as a
  tap" in the CI log each time. Any other
  miss fails. 100% coverage stays; retries
  are allowed only like this one: tied to a
  detected stall sign, never blind. When CI
  runs a test session once more is the
  template's rule, at the release pinned
  (`launch-stall.py` and its `AGENTS.md`):
  only on a detected stall sign, never blind,
  with a warning and a summary line. Any
  other failure stands, a failed screen jump
  included. One UI test taps first on
  purpose, so the stall path runs every time.
  App Store posters are drawn with Core
  Graphics (`Poster`, in the `Screens`
  package), with no retry: SwiftUI's
  `ImageRenderer` now and then stalled on the
  GPU-less runners and drew them all black.
- Don't end a UI test, or a step of
  one, with `app.terminate()`: the next
  `App.start` closes the app anyway, and
  an explicit terminate now and then hung
  on CI for a minute, then failed the
  run ("Failed to terminate", pid 0).
- What slows CI (measured in an app made
  from this template, gastly92/novarena
  PR #33): on the 3-core runners the iOS
  simulator keeps the load at 300-600 for
  the whole test run (widgets,
  wallpapers, accounts, Health,
  shortcuts), so each app launch takes
  10-15 s. Moving that work around
  (building in each shard, booting during
  the build), pausing iOS services, or
  caching a booted simulator didn't help.
  Launching less did, so UI tests show
  screens within one launch: with
  `-screenJumps`, `ScreenHost`'s
  `screenJumps` shows a hidden toggle
  opening a button for each screen, which
  resets the store, settings and ChatGPT
  account for it (`AppLaunch.reset`, as a
  launch on it would) and builds it
  afresh. A test opens a screen with
  `App.show(screen)`: the first launches,
  the rest jump within that app,
  launching again (logged) only if a jump
  fails, e.g. a sheet left open.
  `LocalizationCheck` checks every screen
  in one launch the same way and fails a
  screen whose jump fails; only the store
  error, which needs a store that failed
  at launch, gets its own. A test of the
  jump itself uses `app.jump(to:)`, which
  fails instead of launching the app
  (`JumpTests`). Tests that need launch
  arguments, a kept store or to launch
  again (`app.launch()`) use `App.start`.
  When a screen depends on something new
  (a setting, a file), reset it in
  `AppLaunch.reset` too.
- The jumps (`screenJumps`, for the app),
  `ScreenJumping` and
  `LocalizationCheck` (for UI tests) and
  `Poster` (for unit tests) are
  the template's `Screens` package,
  which `project.yml` lists from `.ci`
  (the template's `.github` at the
  release this repo pins), so a release
  bump brings its fixes; never edit it
  in `.ci`. The app keeps what's its
  own: `ScreenID` (`Sendable`, and
  `Jumpable` in `ScreenState.swift`),
  what a jump resets and the check's
  allow-lists.
- In `@MainActor` tests, wait with
  `await fulfillment(of:)`, never
  `wait(for:)`: it blocks the main actor,
  so work that needs it never runs. Keep
  a `ModelContainer` alive as long as any
  context from it: a context whose
  container was freed crashes.
- Read many elements in one accessibility
  snapshot (`app.snapshot()`), not
  element by element: hundreds of separate
  queries a screen timed out when a runner
  stalled.
- Snapshot tests take a picture of every
  `ScreenID` with `Looks.check` in light,
  dark and large text (on a screen three
  phones tall, so long screens show in full),
  on a fixed day (`\.now`; views read "today"
  from it, not `Date()`). Images live in
  `OneVeryLastStoryTests/__Snapshots__/`.
  How images are recorded and compared is the
  template's, at the release pinned (its
  `AGENTS.md`, "Building", with
  `docs/SNAPSHOT-APP.md` and
  `docs/IOS-UPDATES.md`): missing images, the
  `record-snapshots` label, the `Snapshots`
  hold, the iOS saved in
  `__Snapshots__/iOS.txt` and the precision.
  What to do here: CI commits missing images
  to the PR branch, so fetch before pushing
  again, and look at them in that commit, as
  a new image was only compared with itself.
  After an intended visual change, add the
  `record-snapshots` label first, then push,
  and don't delete images in that push; the
  label comes off after one recording, so a
  later visual change needs it again. A
  failed comparison uploads `snapshot-diffs`.
  A run GitHub holds behind "Approve and run"
  is the owner's to approve: inspect it,
  never approve it yourself. Re-record after
  Xcode, iOS or snapshot library updates.
  Nothing animated on a snapshot screen (a
  `ProgressView` spinner draws a different
  frame each run): use a still image. Don't
  loosen `precision: 0.9999`: at 0.99 a
  changed date format passed.
  Tests run in US English and UTC whatever
  the simulator's settings (`project.yml`
  scheme, `App.start`).
- Test-only Swift packages are declared in
  `Packages/TestSupport/Package.swift`
  (pinned with `exact:`), which tests
  `import TestSupport` to get. Dependabot
  opens weekly PRs for them, and daily
  ones for the GitHub Actions and the
  template's release:
  check CI and summarize what changed
  (release notes); the user merges. If
  snapshots change, re-record them before
  merging.
- CI's `actionlint` and `ShellCheck` checks
  (steps of the template's `Quick checks`
  job) run actionlint on `.github/workflows/`
  and ShellCheck on every `*.sh`. The session
  start hook installs both, at the versions
  the template pins, so run them before
  pushing workflow or script changes. Without
  that hook, run `bash .github/setup-ci.sh`
  and add `~/.cache/app-venv/bin` to `PATH`.
- `.github/scripts` is not this repo's: it is
  an ignored link into `.ci` (the template's
  `.github` at the release pinned), which
  `.github/setup-ci.sh` makes and
  `.gitignore` lists. Git tracks nothing in
  it, so a file added or edited there never
  reaches a commit or CI; locally it may
  linger and skew later checks, or be lost
  when `.ci` is made again, so put nothing
  there. This app's own scripts live in
  tracked paths outside it (none yet: e.g.
  `.github/<name>.sh`; the Worker's code is
  in `src/`), and workflows and docs name
  them there. A fix to a shared script is
  made in `Gastly92/ios-template` and arrives
  with a release.
- Periphery (CI step after the build)
  fails on unused code. Delete it rather
  than ignore it; no `periphery:ignore`
  comments. For a real false positive,
  restructure the code or ask the user.
- Saved data (SwiftData): until 1.0.0
  the schema may change and break old
  saves (the maintainer, 2026-12-24: the
  only tester). From 1.0.0 on, saved data
  must never be lost. The models are in
  `Models/Schema.swift` (`SchemaV2`, used
  through aliases such as `Campaign`),
  frozen from 1.0.0 on: never edit a
  schema released then. To change a stored
  model after that, follow the steps in
  that file: a
  new schema version, a migration stage,
  and a test that the previous version's
  data opens (`StoreTests`). `AppStore`
  opens the store (in memory for UI and
  snapshot tests); if it can't,
  `StoreErrorView` shows instead.
- Seed data (`SeedData`) fills the
  screens that need it in UI tests,
  snapshots and App Store screenshots
  (`ScreenID.isSeeded`, or launching with
  `-seedData`). Its text stands for
  what a user typed, so
  `LocalizationTests` lets it through.
- No notifications: the daily reminder
  was removed in 0.5.9. `AppLaunch` only
  drops one an older build scheduled.
- Settings use `@AppStorage` with the
  `UserDefaults` `AppLaunch` passes in (an
  emptied suite in UI tests, set up per
  screen by `ScreenID.prepare`).
- The Xcode project is generated from
  `project.yml` by XcodeGen. Never add a
  `.xcodeproj`; put new source files under
  `OneVeryLastStory/` (picked up
  automatically) and build settings in
  `project.yml`. Info.plist is generated from
  `INFOPLIST_KEY_*` settings there. Add
  permission strings the same way.
- After pushing, check CI with the GitHub
  MCP tools (`actions_list`,
  `get_job_logs`) and fix failures before
  calling the work done. Re-read Swift
  changes carefully first, since each CI
  round trip takes a few minutes.

## Shipping to the phone (TestFlight)
- `.github/workflows/testflight.yml`
  (manual, `workflow_dispatch`) archives,
  cloud-signs with an App Store Connect
  API key, uploads to TestFlight, and tags
  the commit (e.g. `v0.4.6-build12`).
- One-time setup (bundle ID, App Store
  Connect app, an API key, and the repo
  secrets `APPLE_TEAM_ID`,
  `ASC_ISSUER_ID`, `ASC_KEY_ID` and
  `ASC_KEY_P8`): the steps are in
  `docs/NEW-APP.md`; walk the user through
  them. Never print, log, or ask for the
  secrets.
- Walking the user through any setup (this
  guide, the snapshot app, iCloud): in the
  chat, one step at a time, waiting for
  each, never only in a PR description.
  Ask for a one-time setting before the
  step that would trip over it. Give each
  page's direct link; ask the user to
  copy a value only in the step that
  pastes it; put every name or value to
  copy in its own code block (a table
  cell can't be copied alone).
- When asked to ship or test on the
  phone, trigger it with
  `actions_run_trigger` (`run_workflow`,
  `workflow_id: testflight.yml`,
  `ref: main`), or a REST dispatch of
  `testflight.yml` on `main` where that
  tool is missing. Check first that no
  TestFlight run is going. Verify the log
  shows "Upload succeeded" and the new
  `v<version>-build<N>` tag. Apple then
  processes the build, which has taken
  about two hours before it shows in
  TestFlight (with Apple's email); the
  workflow can't see that step, so don't
  promise a time.
- Version scheme (`MARKETING_VERSION` in
  `project.yml`; Apple allows only three
  numbers): a new app starts at 0.0.1.
  Before 1.0, `0.<step>.0` when a planned
  step lands, patch for fixes between
  steps, bumped in the same PR. Never
  upload 1.0.0 early: App Store Connect
  won't take a lower version after it.
  1.0.0 is the first App Store release;
  after that, patch for bug fixes, minor
  for new features. Build number =
  workflow run number (automatic).
- iOS 17+, iPhone only, portrait.
  `ITSAppUsesNonExemptEncryption` is NO;
  keep it that way unless adding real
  encryption.
- Capabilities that need entitlements
  (HealthKit, push, iCloud, App Groups)
  need extra signing setup: a
  `.entitlements` file via `project.yml`,
  the capability enabled on the App ID,
  and the file named in `testflight.yml`
  (`entitlements:`): it archives with
  `CODE_SIGNING_ALLOWED=NO`, so the
  shared workflow signs them in and checks
  the signed app has each
  (`entitlements.sh`). Run it with
  `upload` off to check without
  uploading. iCloud sync
  step by step, with what was learned
  building it: `docs/ICLOUD.md`.
- Keep the privacy manifest
  (`OneVeryLastStory/PrivacyInfo.xcprivacy`)
  and the privacy page (`site/privacy.html`)
  true to what the app does: update both when
  adding tracking, collected data, or APIs
  Apple requires a reason for (e.g.
  `UserDefaults` / `@AppStorage`: reason
  `CA92.1`). `PrivacyInfoTests` checks the
  manifest.
- Claims about the app are accurate and
  scoped, wherever they appear: the App Store
  listing and its privacy answers, posters
  and captions, `site/`, the README and
  in-app copy. Say what the app itself does,
  not what happens to the user's data
  everywhere. Before writing "nothing leaves
  the phone", "offline", "no data collected"
  or the like, account for each way out: what
  the user shares or saves on purpose (the
  Share Sheet, Files, Photos), what the
  system syncs or backs up (iCloud, CloudKit,
  device backups, App Groups and the
  Keychain), and every outside service the
  app or its backend talks to (an API, a
  sign-in, a bank or AI provider). Name the
  exception or narrow the claim, and keep the
  listing, the privacy manifest and the
  privacy page saying the same thing. A claim
  no test or code path backs is rewritten or
  dropped. For the iPhone app: stories,
  dice and the ledger are stored only on the
  phone (the system's backups include them),
  and each turn is sent from the phone to
  OpenAI once the player signs in with
  ChatGPT; nothing goes through a server of
  ours. Say both, as `site/privacy.html`
  does. The MCP server is a separate thing,
  deployed on its own: only people who use
  that service have campaigns in its
  Cloudflare D1, and the app's pages and
  listing must not imply the app uses it.
- `site/` holds the App Store support and
  privacy pages; `pages.yml` publishes
  them to GitHub Pages (calling
  `app-pages.yml`) on each push to
  `main` that changes them, at
  `https://<owner>.github.io/<repo>/` and
  `.../privacy.html` (the URLs App Store
  Connect asks for). Keep the support page
  true to the app's features.
- App Store screenshots: `AppStoreTests`
  draws them with `AppStoreShots` from the
  same screens as the snapshots, framed
  and captioned by `Poster` (the
  `Screens` package's `Posters` product,
  so a release bump brings its fixes; the
  app keeps its shots, captions and
  colors), at the sizes App Store
  Connect takes; the images to upload are
  in
  `OneVeryLastStoryTests/__Snapshots__/AppStoreTests/`.
  Update the shots and captions when a
  pictured screen or a listed feature
  changes.
- The app icon comes from
  `.github/scripts/app-icon.sh <mark>
  <color> <color>` (a letter or two on a
  gradient, in light, dark and tinted),
  and the product page header from
  `.github/scripts/app-header.sh`. Both
  run in the cloud session (ImageMagick).
  Use the same colors in `AppStoreTests`.
