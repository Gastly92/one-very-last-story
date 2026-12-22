@testable import OneVeryLastStory
import SwiftData
import XCTest

@MainActor
final class AppLaunchTests: XCTestCase {
  /// An in-memory store, whatever is asked.
  private let memory: AppLaunch.Opener =
    { _ in
      try AppStore.open(inMemory: true)
    }

  private func launch(
    _ args: [String]
  ) -> AppLaunch {
    AppLaunch(arguments: args, open: memory)
  }

  func testNormalLaunch() {
    let normal = launch([])
    XCTAssertFalse(normal.isUITesting)
    XCTAssertEqual(normal.screen, .campaigns)
    XCTAssertEqual(
      normal.defaults, .standard
    )
  }

  func testUITestsPickAScreen() {
    let shown = launch([
      "-uiTesting",
      "-showScreen",
      "pitchIdea",
    ])
    XCTAssertTrue(shown.isUITesting)
    XCTAssertEqual(shown.screen, .pitchIdea)
    XCTAssertEqual(
      shown.defaults.string(
        forKey: Opening.draftKey
      ),
      SeedData.idea
    )
    let unknown = launch([
      "-uiTesting", "-showScreen", "nope",
    ])
    XCTAssertEqual(
      unknown.screen, .campaigns
    )
  }

  /// The hidden screen buttons only in UI
  /// tests that ask for them.
  func testJumps() {
    XCTAssertFalse(
      launch(["-uiTesting"]).jumpable
    )
    XCTAssertTrue(
      launch([
        "-uiTesting", "-screenJumps",
      ]).jumpable
    )
    XCTAssertFalse(
      launch(["-screenJumps"]).jumpable
    )
  }

  /// A jump leaves the store and the
  /// settings as a launch on its screen
  /// does, whatever the screen before
  /// left.
  func testReset() throws {
    let seeded = launch([
      "-uiTesting",
      "-showScreen",
      "pitchIdea",
    ])
    let defaults = seeded.defaults
    let context = try seeded.store.get()
      .mainContext
    let all = FetchDescriptor<Campaign>()
    defaults.set(true, forKey: "leftover")
    try AppLaunch.reset(
      context,
      defaults: defaults,
      for: .campaignPending
    )
    let pending = try context.fetch(all)
    XCTAssertEqual(pending.count, 1)
    XCTAssertNotNil(
      pending.first?.save?.pending
    )
    XCTAssertNil(
      defaults.object(forKey: "leftover")
    )
    XCTAssertEqual(
      defaults.string(
        forKey: Opening.draftKey
      ),
      ""
    )
    try AppLaunch.reset(
      context,
      defaults: defaults,
      for: .pitchIdea
    )
    XCTAssertEqual(
      try context.fetchCount(all), 0
    )
    XCTAssertEqual(
      defaults.string(
        forKey: Opening.draftKey
      ),
      SeedData.idea
    )
  }

  func testSeededScreensGetACampaign()
    throws {
    let seeded = launch([
      "-uiTesting", "-showScreen", "dice",
    ])
    let container = try seeded.store.get()
    let all = try container.mainContext
      .fetch(FetchDescriptor<Campaign>())
    XCTAssertEqual(
      all.first?.save?.log.first?
        .rolls.first?.result,
      SeedData.roll
    )
    XCTAssertEqual(all.count, 1)
  }

  func testWhereTheStoreIs() throws {
    let normal = AppLaunch.configuration([])
    XCTAssertFalse(
      normal.isStoredInMemoryOnly
    )
    let testing = AppLaunch.configuration([
      "-uiTesting",
    ])
    XCTAssertTrue(
      testing.isStoredInMemoryOnly
    )
    let kept = AppLaunch.configuration([
      "-uiTesting", "-keepData",
    ])
    let file = AppLaunch.testStore
    XCTAssertEqual(kept.url, file)
    try Data().write(to: file)
    _ = AppLaunch.configuration([
      "-uiTesting",
      "-keepData",
      "-resetData",
    ])
    XCTAssertFalse(
      FileManager.default.fileExists(
        atPath: file.path()
      )
    )
  }

  func testStoreErrorScreenFails() {
    let failed = launch([
      "-uiTesting",
      "-showScreen",
      "storeError",
    ])
    XCTAssertThrowsError(
      try failed.store.get()
    )
  }
}
