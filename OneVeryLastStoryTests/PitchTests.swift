@testable import OneVeryLastStory
import XCTest

/// What a story was written from, and its
/// name.
@MainActor
final class PitchTests: XCTestCase {
  private let idea = "Two rival bakers"

  /// What the save keeps of a story written
  /// from `words`.
  private func pitch(
    _ words: String
  ) async -> Pitch? {
    var begun: [Campaign] = []
    let problem = await Opening.write(
      words,
      with: SampleWriter(),
      style: nil,
      at: .distantPast
    ) { begun.append($0) }
    XCTAssertNil(problem)
    return begun.first?.save?.pitch
  }

  /// The idea is kept with the story, as it
  /// was typed.
  func testIdea() async {
    let pitch = await pitch(" \(idea)\n")
    XCTAssertEqual(pitch, Pitch(idea: idea))
    XCTAssertEqual(pitch?.title, "Your idea")
    XCTAssertEqual(pitch?.lines, [idea])
  }

  /// A surprise says so, with what the app
  /// drew, if the writer used that.
  func testSurprise() async throws {
    let plain = await pitch(" ")
    XCTAssertEqual(plain, Pitch())
    XCTAssertEqual(plain?.lines, [])
    let spark = Spark { _ in 0 }
    var opening = await SampleWriter()
      .open("")
    opening.spark = spark
    let drawn = try XCTUnwrap(
      opening.campaign(at: .distantPast)
        .save?.pitch
    )
    XCTAssertEqual(
      drawn.title, "A surprise"
    )
    XCTAssertEqual(drawn.lines, spark.drawn)
    XCTAssertEqual(
      drawn.lines.first, "a heist"
    )
  }

  /// A story from before has none.
  func testOlder() throws {
    let data = try JSONEncoder().encode(
      Save.start()
    )
    let old = try JSONDecoder().decode(
      Save.self, from: data
    )
    XCTAssertNil(old.pitch)
  }

  /// A new name is trimmed and cut, and a
  /// blank one changes nothing.
  func testRename() {
    let story = Campaign.sample(
      at: .distantPast
    )
    story.rename("  The Ferry \n")
    XCTAssertEqual(story.title, "The Ferry")
    story.rename(" ")
    XCTAssertEqual(story.title, "The Ferry")
    story.rename(
      String(repeating: "a", count: 90)
    )
    XCTAssertEqual(
      story.title.count, Campaign.titleLength
    )
  }
}
