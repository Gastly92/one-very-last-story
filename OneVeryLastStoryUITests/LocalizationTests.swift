import XCTest

/// Every screen's visible text is
/// translatable (see `LocalizationCheck`).
final class LocalizationTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = true
  }

  @MainActor
  func testEveryScreen() {
    let check = LocalizationCheck(
      // The system's own text: an error
      // description.
      systemIDs: ["errorDetails"],
      // The reviewer's question stands for
      // what an AI wrote (`SeedData`),
      // and the signed-in account's email
      // address.
      userText: [
        "Which pouch holds the coins?",
        "player@example.com",
      ]
    )
    check.run(ScreenID.allCases)
  }
}
