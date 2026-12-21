@testable import OneVeryLastStory
import XCTest

/// Look around: the request for a picture
/// of the scene, what comes back, and
/// what the screen says.
@MainActor
final class PainterTests: XCTestCase {
  private let picture = SamplePainter.picture

  /// A painter answered by `events`.
  private func painter(
    _ events: [String]
  ) -> (ChatGPTPainter, FakeTransport) {
    let transport = FakeTransport(
      [.models, .answer(events)]
    )
    let painter = ChatGPTPainter(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test"
    )
    return (painter, transport)
  }

  /// The image tool's finished item.
  private func painted(
    _ result: String
  ) -> String {
    SSE.item(
      [
        "type": "image_generation_call",
        "result": result,
      ]
    )
  }

  /// The painter sends the story,
  /// unstored and streamed, with only the
  /// image tool, and returns its picture.
  func testPaints() async throws {
    let (painter, transport) = self.painter(
      [
        SSE.text("Here."),
        painted(
          picture.base64EncodedString()
        ),
      ]
    )
    let data = try await painter.paint(
      Save.start()
    )
    XCTAssertEqual(data, picture)
    XCTAssertFalse(picture.isEmpty)
    let sent = await transport.replies
      .requests
    let request = try XCTUnwrap(sent.last)
    let body = try request.json()
    XCTAssertEqual(
      body["model"] as? String, "gpt-test"
    )
    XCTAssertEqual(
      body["store"] as? Bool, false
    )
    XCTAssertEqual(
      body["stream"] as? Bool, true
    )
    let tools = body["tools"]
      as? [[String: Any]]
    XCTAssertEqual(
      tools?.compactMap { $0["type"] }
        as? [String],
      ["image_generation"]
    )
    XCTAssertTrue(
      try request.prompt().contains(
        Save.start().intro[0]
      )
    )
  }

  /// An answer with no picture, or one
  /// that isn't base64, or whose bytes
  /// aren't a picture, fails.
  func testNoPicture() async {
    let text = Data("words".utf8)
    let words = text.base64EncodedString()
    XCTAssertFalse(text.isPicture)
    XCTAssertTrue(picture.isPicture)
    let answers = [
      [], [painted("%%")], [painted(words)],
    ]
    for events in answers {
      let (painter, _) = self.painter(events)
      do {
        _ = try await painter.paint(
          Save.start()
        )
        XCTFail("Painted nothing")
      } catch {
        XCTAssertEqual(
          error as? ChatGPTError,
          .failed(ChatGPT.noPicture)
        )
      }
    }
  }

  /// The screen shows the picture, or
  /// says why there's none, with the
  /// error itself.
  func testLook() async {
    let shown = await Look.paint(
      Save.start(), with: SamplePainter()
    )
    XCTAssertEqual(shown, .shown(picture))
    XCTAssertEqual(shown.picture, picture)
    XCTAssertEqual(
      shown.action, "Paint it again"
    )
    XCTAssertNil(shown.status)
    XCTAssertNil(shown.detail)
    XCTAssertNil(Look.idle.status)
    XCTAssertNil(Look.idle.picture)
    XCTAssertEqual(
      Look.idle.action, "Paint the scene"
    )
    XCTAssertTrue(Look.painting.isPainting)
    XCTAssertEqual(
      Look.painting.status?.prefix(7),
      "ChatGPT"
    )
    let errors: [(ChatGPTError, String)] = [
      (.signedOut, "Your ChatGPT sign-in"),
      (.usageLimit, "Your ChatGPT plan"),
      (.failed("x"), "ChatGPT couldn’t"),
    ]
    for (error, start) in errors {
      let failed = await Look.paint(
        Save.start(), with: Broken(error)
      )
      XCTAssertEqual(
        failed.status?.hasPrefix(start),
        true
      )
      XCTAssertEqual(
        failed.detail,
        String(describing: error)
      )
    }
  }

  /// A stalled painter stops when its
  /// task is cancelled (the screen
  /// closed): no picture.
  func testCancelled() async {
    let task = Task {
      await Look.paint(
        Save.start(),
        with: SamplePainter(stalls: true)
      )
    }
    task.cancel()
    let look = await task.value
    XCTAssertNil(look.picture)
    XCTAssertNotNil(look.detail)
  }

  /// ChatGPT paints with the picked model,
  /// unless tests asked for the sample.
  func testChoice() throws {
    let name = "PainterTests"
    let defaults = try XCTUnwrap(
      UserDefaults(suiteName: name)
    )
    defaults.removePersistentDomain(
      forName: name
    )
    defaults.set(
      "second", forKey: Narrators.modelKey
    )
    let live = Narrators.painter(
      access: FakeAccess(),
      defaults: defaults
    ) as? ChatGPTPainter
    XCTAssertEqual(live?.preferred, "second")
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertTrue(
      Narrators.painter(
        access: FakeAccess(),
        defaults: defaults
      ) is SamplePainter
    )
  }
}

/// A painter that fails.
private struct Broken: Painter {
  let error: ChatGPTError

  init(_ error: ChatGPTError) {
    self.error = error
  }

  func paint(_: Save) throws -> Data {
    throw error
  }
}
