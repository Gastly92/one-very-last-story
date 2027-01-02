import XCTest

final class CampaignsTests: XCTestCase {
  private let title = "The Watchtower"

  /// The list, with the seeded campaign.
  @MainActor
  private func list() -> App {
    App.show(.campaigns)
  }

  /// Static text containing `words`.
  @MainActor
  private func text(
    _ app: App,
    containing words: String
  ) -> XCUIElement {
    let has = NSPredicate(
      format: "label CONTAINS %@", words
    )
    return app.staticTexts
      .matching(has).firstMatch
  }

  /// Starts the sample from the
  /// new-adventure sheet (the sample
  /// writer's surprise), plays a turn, then
  /// quits and reopens to the same story and
  /// character sheet. The store is kept on
  /// disk across the launches.
  @MainActor
  func testPlaysAndResumes() {
    continueAfterFailure = false
    let keep = ["-keepData"]
    var app = App.start(
      screen: .campaignsEmpty,
      arguments: keep + ["-resetData"]
    )
    app.button("New story").tap()
    // The sample writer opens the sample.
    app.button("Surprise me").tap()
    // A tap plays a suggestion.
    app.button("Climb the stairs").tap()
    let stranger = text(
      app, containing: "a stranger sits"
    )
    XCTAssertTrue(stranger.appears())
    // Up to what the player did, and back
    // down to the latest line.
    app.button("Previous message").tap()
    app.button("Latest").tap()
    XCTAssertTrue(stranger.exists)

    app = App.start(
      screen: .campaignsEmpty,
      arguments: keep
    )
    app.button(title).tap()
    let resumed = text(
      app, containing: "a stranger sits"
    )
    XCTAssertTrue(resumed.appears())
    XCTAssertTrue(
      app.text("Climb the stairs").exists
    )
    XCTAssertFalse(
      app.button("Climb the stairs").exists
    )
    checkCharacter(app)
  }

  /// The character sheet shows the
  /// sample's layer, and how the story is
  /// told can be changed on its own
  /// screen.
  @MainActor
  private func checkCharacter(_ app: App) {
    app.button("Character").tap()
    // A LabeledContent row can read as one
    // element: the layer, with its value.
    let shown = "10 of 10"
    let has = NSPredicate(
      format: "label CONTAINS %@ OR "
        + "value == %@",
      shown,
      shown
    )
    let all = app.descendants(matching: .any)
    let health = all.matching(has).firstMatch
    XCTAssertTrue(health.appears())
    let back = app.navigationBars.buttons
      .element(boundBy: 0)
    back.tap()
    app.button("Skills").tap()
    XCTAssertTrue(
      app.bar("Skills").appears()
    )
    back.tap()
    app.button("How it’s told").tap()
    let tone = NSPredicate(
      format: "label BEGINSWITH %@", "Tone"
    )
    app.buttons.matching(tone)
      .firstMatch.tap()
    app.button("Dark").tap()
    let dark = NSPredicate(
      format: "label CONTAINS %@ OR "
        + "value == %@",
      "Dark",
      "Dark"
    )
    let picked = app.buttons.matching(dark)
      .firstMatch
    XCTAssertTrue(picked.appears())
  }

  /// The turn box, a text field or, as it
  /// grows, a text view.
  @MainActor
  private func field(
    _ app: App
  ) -> XCUIElement {
    app.descendants(matching: .any)
      .matching(identifier: "turnField")
      .firstMatch
  }

  /// Whether a line of the story is
  /// somewhere else than `start`, or
  /// scrolled out of sight.
  @MainActor
  private func moved(
    _ line: XCUIElement,
    from start: CGFloat
  ) -> Bool {
    !line.exists
      || abs(line.frame.minY - start) > 1
  }

  /// A turn with a check plays; its roll
  /// shows in the journal's rolls, the
  /// turn can be flagged as wrong, and the
  /// sample ends; the way up starts again
  /// from the new turn. No typing: a tap
  /// on the
  /// box can be lost when CI's runner
  /// stalls. Typed turns are unit tested
  /// (`SampleTests`).
  @MainActor
  func testCheckRolls() {
    let app = App.show(.campaign)
    let field = field(app)
    // Up to the first turn's message
    // moves the story (0.7.1 to 0.7.7 it
    // didn't). There's none before it,
    // so up again goes to the story's
    // first line.
    let opening = text(
      app, containing: "Rain drums"
    )
    XCTAssertTrue(opening.appears())
    let start = opening.frame.minY
    let previous = app.button(
      "Previous message"
    )
    previous.tap()
    XCTAssertTrue(
      moved(opening, from: start)
    )
    previous.tap()
    XCTAssertTrue(opening.isHittable)
    // The story is long: down brings its
    // ideas out from under the text box.
    let latest = app.button("Latest")
    latest.tap()
    let dagger = app.button(
      "Draw your dagger"
    )
    XCTAssertLessThanOrEqual(
      dagger.frame.maxY, field.frame.minY
    )
    // Down goes as far as the story
    // scrolls: from the very bottom it
    // moves nothing (0.7.8 scrolled back
    // up).
    app.swipeUp()
    let end = dagger.frame.minY
    latest.tap()
    XCTAssertFalse(moved(dagger, from: end))
    dagger.tap()
    // The story ends, so the box goes.
    XCTAssertTrue(field.disappears())
    // Up to the new turn's message.
    previous.tap()
    app.button("Journal").tap()
    // The rolls are the journal's last
    // section: scroll to their count.
    app.swipeUp()
    let count = app.text("2 rolls")
    XCTAssertTrue(count.appears())
    // Under the rolls, how the turns went:
    // the newest turn, below the counts,
    // takes a flag.
    app.button("How turns went").tap()
    XCTAssertTrue(
      app.bar("Turns").appears()
    )
    app.swipeUp()
    app.swipeUp()
    app.button("Flag as wrong")
      .firstMatch.tap()
    let flagged = app.button("Remove flag")
    XCTAssertTrue(flagged.appears())
  }

  /// An unfinished turn with no roll yet
  /// can be dropped.
  @MainActor
  func testDiscardsUnfinishedTurn() {
    let app = App.show(.campaignPending)
    app.button("Discard turn").tap()
    XCTAssertTrue(field(app).appears())
    XCTAssertFalse(
      app.button("Finish turn").exists
    )
  }

  /// Touch and hold a suggestion to edit
  /// it in the box before sending. A press
  /// read as a tap plays it: launching
  /// again starts the screen afresh (its
  /// store is in memory).
  @MainActor
  func testEditsAnIdea() {
    let app = App.start(screen: .campaign)
    app.swipeUp()
    let idea = "Listen to the story"
    let played = text(
      app, containing: "three gold coins"
    )
    app.menuItem(
      "Edit",
      on: app.button(idea),
      ifTapped: Tapped(opens: played) {
        app.launch()
        app.swipeUp()
      }
    )
    .tap()
    let typed = field(app).value as? String
    XCTAssertEqual(typed, idea)
    XCTAssertFalse(played.exists)
    app.button("Send").tap()
    XCTAssertTrue(played.appears())
  }

  /// Signed out, an unfinished turn can't
  /// be finished until the player signs in,
  /// but one with no roll yet can still be
  /// dropped.
  @MainActor
  func testSignedOutUnfinishedTurn() {
    let app = App.show(
      .campaignSignedOutPending
    )
    let discard = app.button("Discard turn")
    XCTAssertTrue(discard.appears())
    XCTAssertFalse(
      app.button("Finish turn").exists
    )
    discard.tap()
    XCTAssertTrue(discard.disappears())
  }

  /// Signed in, an adventure says once that
  /// ChatGPT plays turns on the player's
  /// plan, with a link to its usage, before
  /// the turn box shows.
  @MainActor
  func testPlanNotice() {
    let app = App.show(.campaignPlanNotice)
    let carryOn = app.button("Continue")
    XCTAssertTrue(carryOn.appears())
    XCTAssertTrue(
      app.links["Manage usage"].exists
    )
    XCTAssertFalse(field(app).exists)
    carryOn.tap()
    XCTAssertTrue(field(app).appears())
  }

  /// An unfinished turn plays to its end.
  @MainActor
  func testFinishesUnfinishedTurn() {
    let app = App.show(.campaignPending)
    let finish = app.button("Finish turn")
    finish.tap()
    XCTAssertTrue(finish.disappears())
    app.button("Journal").tap()
    // The rolls are the journal's last
    // section: scroll to their count.
    app.swipeUp()
    let count = app.text("2 rolls")
    XCTAssertTrue(count.appears())
  }

  @MainActor
  func testOpensSettings() {
    let app = App.start(seeded: true)
    app.button("Settings").tap()
    let bar = app.bar("Settings")
    XCTAssertTrue(bar.appears())
  }

  @MainActor
  func testLongPressDeletes() {
    let app = list()
    let row = app.button(title)
    app.menuItem(
      "Delete",
      on: row,
      ifTapped: app.pushed(title)
    )
    .tap()
    XCTAssertTrue(row.disappears())
  }

  /// Taps first on purpose, so the path for
  /// a long-press read as a tap (see
  /// `menuItem`) runs every time.
  @MainActor
  func testLongPressAfterATap() {
    let app = list()
    let item = app.menuItem(
      "Delete",
      on: app.button(title),
      ifTapped: app.pushed(title)
    ) { $0.tap() }
    XCTAssertTrue(item.exists)
  }
}
