@testable import OneVeryLastStory
import XCTest

/// What a surprise adventure is drawn
/// from.
final class SparkTests: XCTestCase {
  /// A draw takes one from each list, at
  /// the index picked: any of them, left
  /// to chance.
  func testSpark() {
    let last = Spark { $0 - 1 }
    XCTAssertEqual(
      last.kind, Spark.kinds.last
    )
    XCTAssertEqual(
      last.place, Spark.places.last
    )
    XCTAssertEqual(
      last.hero, Spark.heroes.last
    )
    XCTAssertEqual(
      last.trouble, Spark.troubles.last
    )
    let drawn = Spark()
    XCTAssertTrue(
      Spark.kinds.contains(drawn.kind)
    )
    XCTAssertTrue(
      Spark.places.contains(drawn.place)
    )
    XCTAssertTrue(
      Spark.heroes.contains(drawn.hero)
    )
    XCTAssertTrue(
      Spark.troubles.contains(drawn.trouble)
    )
    for list in [
      Spark.kinds, Spark.places,
      Spark.heroes, Spark.troubles,
    ] {
      XCTAssertEqual(
        Set(list).count, list.count
      )
    }
  }
}
