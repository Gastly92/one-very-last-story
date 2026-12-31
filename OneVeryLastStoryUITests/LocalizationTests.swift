import ScreenTests
import XCTest

/// Every screen's visible text is
/// translatable (the template's shared
/// `LocalizationCheck`).
final class LocalizationTests: XCTestCase {
  /// Launches on `screen` with `arguments`.
  @MainActor
  private func launch(
    _ screen: ScreenID,
    _ arguments: [String]
  ) -> App {
    App.start(
      screen: screen,
      arguments: arguments
    )
  }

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
      // what an AI wrote (`SeedData`), as
      // do the journal's entries and what
      // each is to the character, the
      // companions' names, the pools and
      // skills, needs, a lasting harm, an
      // item's name and note, the
      // signed-in account's email address,
      // and its models' names.
      userText: [
        "Which pouch holds the coins?",
        "A stolen queen bee",
        "Iron chest",
        "Bram",
        "Oilskin",
        "Nerve",
        "Feathers",
        "Soot",
        "A crow that follows you.",
        "The stranger",
        "Came in from the rain.",
        "wary",
        "Chill",
        "a fire and dry clothes",
        "Hunger",
        "Peckish",
        "Sleep",
        "Rested",
        "with sleep",
        "Mana",
        "Stamina",
        "Spark",
        "Lights a small flame.",
        "Lockpicking",
        "Steady hands with a pick.",
        "Night eyes",
        "Nimble",
        "Light on their feet.",
        "Heavy sleeper",
        "You see well in the dark.",
        "satchel",
        "Burns for six hours.",
        "Mara",
        "Bring the ferryman his toll.",
        "moonflower",
        "Cold hands",
        "player@example.com",
        "Sample Model",
        "Sample Mini",
      ]
    )
    // One launch for the screens, jumping
    // between them (a failed jump fails
    // its screen); the store error opens
    // through the real failure at launch.
    let jumped = ScreenID.allCases.filter {
      $0 != .storeError
    }
    check.run(jumped, launch: launch)
    check.run([.storeError], launch: launch)
  }
}
