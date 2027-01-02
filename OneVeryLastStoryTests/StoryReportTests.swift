import CoreTransferable
@testable import OneVeryLastStory
import UniformTypeIdentifiers
import XCTest

/// The report shared from the Turns screen.
@MainActor
final class StoryReportTests: XCTestCase {
  private let report = StoryReport(
    title: "The Lock/Key: \\One\nTwo",
    save: SeedData.played()
  )

  /// A name a file can have, cut if it's
  /// long.
  func testName() {
    XCTAssertEqual(
      report.name,
      "The Lock Key   One Two report.txt"
    )
    let long = StoryReport(
      title: String(
        repeating: "n", count: 99
      ),
      save: report.save
    )
    XCTAssertEqual(
      long.name.count,
      StoryReport.nameLength + 11
    )
  }

  /// The file holds the whole save and which
  /// app wrote it, and reads back.
  func testFile() throws {
    let url = try report.file()
    let data = try Data(contentsOf: url)
    try FileManager.default
      .removeItem(at: url)
    let all = try XCTUnwrap(
      JSONSerialization.jsonObject(
        with: data
      ) as? [String: Any]
    )
    XCTAssertEqual(
      Set(all.keys),
      [
        "app", "system", "title", "save",
        "shared", "turn",
      ]
    )
    let save = try JSONSerialization.data(
      withJSONObject: XCTUnwrap(all["save"])
    )
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: save
      ),
      report.save
    )
  }

  /// The Share Sheet gets it as a text file.
  func testShared() async {
    let shared = report
    let provider = NSItemProvider()
    provider.register(shared)
    let text = UTType.plainText.identifier
    let sent = expectation(
      description: "sent"
    )
    _ = provider.loadDataRepresentation(
      for: .plainText
    ) { data, _ in
      XCTAssertEqual(data?.isEmpty, false)
      sent.fulfill()
    }
    await fulfillment(of: [sent])
    XCTAssertTrue(
      provider.registeredTypeIdentifiers
        .contains(text)
    )
  }
}
