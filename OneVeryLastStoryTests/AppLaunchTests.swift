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
    XCTAssertTrue(
      normal.notifier is PhoneNotifier
    )
    XCTAssertEqual(
      normal.defaults, .standard
    )
  }

  func testUITestsPickAScreen() {
    let shown = launch([
      "-uiTesting",
      "-showScreen",
      "settingsOn",
    ])
    XCTAssertTrue(shown.isUITesting)
    XCTAssertEqual(shown.screen, .settingsOn)
    XCTAssertTrue(
      shown.notifier is SilentNotifier
    )
    let isOn = shown.defaults.bool(
      forKey: Reminder.onKey
    )
    XCTAssertTrue(isOn)
    let unknown = launch([
      "-uiTesting", "-showScreen", "nope",
    ])
    XCTAssertEqual(
      unknown.screen, .campaigns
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
