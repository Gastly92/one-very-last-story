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
      // the signed-in account's email
      // address, and its models' names.
      userText: [
        "Which pouch holds the coins?",
        "A stolen queen bee",
        "player@example.com",
        "Sample Model",
        "Sample Mini",
      ]
    )
    check.run(ScreenID.allCases)
  }
}
