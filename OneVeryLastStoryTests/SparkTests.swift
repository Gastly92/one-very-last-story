@testable import OneVeryLastStory
import XCTest

/// What a surprise adventure is drawn
/// from.
final class SparkTests: XCTestCase {
  /// A draw takes one from each list, at
  /// the index picked: any of them, left
  /// to chance.
  func testSpark() {
    let lists = [
      Spark.kinds, Spark.places,
      Spark.heroes, Spark.troubles,
    ]
    .map { list in
      list.map { String(localized: $0) }
    }
    XCTAssertEqual(
      Spark { $0 - 1 }.drawn,
      lists.compactMap(\.last)
    )
    for (list, word) in zip(
      lists, Spark().drawn
    ) {
      XCTAssertTrue(list.contains(word))
      XCTAssertEqual(
        Set(list).count, list.count
      )
    }
  }
}
