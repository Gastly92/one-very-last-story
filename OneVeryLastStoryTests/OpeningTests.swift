@testable import OneVeryLastStory
import XCTest

/// A new adventure from the player's idea:
/// what it starts with, and what the screen
/// says when it can't be written.
@MainActor
final class OpeningTests: XCTestCase {
  private let opening = Opening(
    title: "The Tide Bargain",
    intro: ["The sea speaks.", "It waits."],
    layers: [
      Opening.Reserve(
        name: "grit", size: 12
      ),
    ],
    items: [
      Stack(item: "gold", count: 3),
      Stack(
        item: "lamp",
        count: 1,
        place: "in your hand"
      ),
    ],
    suggestions: ["Answer it", "Run"]
  )

  /// The adventure starts at full health,
  /// with the opening's story, kit and
  /// suggestions, and nothing played yet.
  func testCampaign() throws {
    let campaign = opening.campaign(
      at: testNow
    )
    XCTAssertEqual(
      campaign.title, "The Tide Bargain"
    )
    XCTAssertEqual(campaign.created, testNow)
    let save = try XCTUnwrap(campaign.save)
    XCTAssertEqual(save.health, 12)
    XCTAssertEqual(save.maxHealth, 12)
    XCTAssertEqual(save.items, opening.items)
    XCTAssertEqual(save.intro, opening.intro)
    XCTAssertEqual(
      save.suggestions, opening.suggestions
    )
    XCTAssertTrue(save.log.isEmpty)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.revision, 0)
  }

  /// The idea is written trimmed and the
  /// adventure it opens begins; nothing
  /// begins if it can't be written.
  func testWrite() async {
    let writer = Writes(opening)
    var begun: [Campaign] = []
    let fine = await Opening.write(
      "  The sea talks \n",
      with: writer,
      style: Style(tone: .dark),
      at: testNow
    ) { begun.append($0) }
    XCTAssertNil(fine)
    XCTAssertEqual(
      begun.map(\.title),
      ["The Tide Bargain"]
    )
    XCTAssertEqual(
      begun.first?.save?.style?.tone, .dark
    )
    let pitches = await writer.pitches
    XCTAssertEqual(
      pitches, ["The sea talks"]
    )
    let problem = await Opening.write(
      "The sea talks",
      with: Fails(ChatGPTError.usageLimit),
      style: nil,
      at: testNow
    ) { begun.append($0) }
    XCTAssertEqual(problem, .usageLimit)
    XCTAssertEqual(begun.count, 1)
  }

  /// A code the app doesn't know never
  /// shows, whatever it says: the screen
  /// gets the answer's status instead.
  func testUnknownCodeStaysHidden() async {
    let secret = "Mira of Saltmarsh"
    let problem = await Opening.write(
      "The sea talks",
      with: Fails(
        ChatGPTError(
          status: 400, code: secret
        )
      ),
      style: nil,
      at: testNow
    ) { _ in XCTFail("It began") }
    XCTAssertEqual(
      problem,
      .failed("ChatGPTError.failed.400")
    )
    XCTAssertEqual(
      problem?.detail,
      "ChatGPTError.failed.400"
    )
  }

  /// Beginning from the typed idea uses it
  /// up; a surprise leaves it for later.
  func testKept() {
    XCTAssertEqual(
      Opening.kept("Bees", writing: "Bees"),
      ""
    )
    XCTAssertEqual(
      Opening.kept("Bees", writing: ""),
      "Bees"
    )
  }

  /// Only an idea with words in it can be
  /// written.
  func testIsIdea() {
    XCTAssertTrue(Opening.isIdea("A thief"))
    XCTAssertFalse(Opening.isIdea(""))
    XCTAssertFalse(Opening.isIdea(" \n "))
  }

  /// The sample writer opens the sample,
  /// titled with the idea.
  func testSampleWriter() async {
    let start = Save.start()
    var steps: [WritingStep] = []
    let sample = await SampleWriter {
      steps.append($0)
    }
    .open("Bees")
    XCTAssertEqual(steps, [.checking])
    XCTAssertEqual(sample.title, "Bees")
    let plain = await SampleWriter()
      .open("")
    XCTAssertEqual(plain.title, Sample.title)
    XCTAssertEqual(sample.intro, start.intro)
    XCTAssertEqual(
      sample.layers.map(\.size), [10]
    )
    XCTAssertEqual(sample.items, start.items)
    XCTAssertEqual(
      sample.suggestions, start.suggestions
    )
  }

  /// A sign-in that ended and a used-up
  /// plan say so; anything else asks to try
  /// again. Each says something different.
  func testProblems() {
    XCTAssertEqual(
      PitchProblem(ChatGPTError.signedOut),
      .signedOut
    )
    XCTAssertEqual(
      PitchProblem(ChatGPTError.usageLimit),
      .usageLimit
    )
    XCTAssertEqual(
      PitchProblem(ReviewError.noCall),
      .failed("ReviewError.noCall")
    )
    let problems = [
      PitchProblem.failed("code"),
      .signedOut, .usageLimit,
    ]
    let messages = problems.map(\.message)
    XCTAssertEqual(Set(messages).count, 3)
    // Only an unknown failure shows a code.
    XCTAssertEqual(
      problems.map(\.detail),
      ["code", nil, nil]
    )
  }

  /// The new-adventure screen tells a
  /// signed-in player before it sends their
  /// idea, even after an upgrade where
  /// they'd read the turn-only notice or
  /// agreed through 0.5.2's switch;
  /// Continue on either notice covers both
  /// screens from 0.5.8 on.
  func testPitchNotice() throws {
    let name = "OpeningNotice"
    let defaults = try XCTUnwrap(
      UserDefaults(suiteName: name)
    )
    defaults.removePersistentDomain(
      forName: name
    )
    let player = ChatGPTAccount.fake(
      .signedIn()
    )
    func needs() -> Bool {
      Narrators.needsPitchNotice(
        access: player, defaults: defaults
      )
    }
    XCTAssertFalse(
      Narrators.needsPitchNotice(
        access: NoAccess(),
        defaults: defaults
      )
    )
    for legacy in [
      Narrators.noticeKey, Narrators.liveKey,
    ] {
      defaults.set(true, forKey: legacy)
      XCTAssertTrue(needs(), legacy)
    }
    Narrators.agree(defaults)
    XCTAssertFalse(needs())
    XCTAssertTrue(
      defaults.bool(
        forKey: Narrators.noticeKey
      )
    )
    defaults.removePersistentDomain(
      forName: name
    )
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertFalse(needs())
  }

  /// ChatGPT writes once signed in, with
  /// the picked model; the sample in tests.
  func testWriter() {
    let defaults = UserDefaults(
      suiteName: "OpeningTests"
    ) ?? .standard
    defaults.removePersistentDomain(
      forName: "OpeningTests"
    )
    defaults.set(
      "second", forKey: Narrators.modelKey
    )
    let live = Narrators.writer(
      access: FakeAccess(),
      defaults: defaults
    ) as? ChatGPTWriter
    XCTAssertEqual(live?.preferred, "second")
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertTrue(
      Narrators.writer(
        access: FakeAccess(),
        defaults: defaults
      ) is SampleWriter
    )
  }
}

/// A writer that opens `opening`, keeping
/// the ideas it was given.
private actor Writes: Writer {
  private let opening: Opening
  private(set) var pitches: [String] = []

  init(_ opening: Opening) {
    self.opening = opening
  }

  func open(_ pitch: String) -> Opening {
    pitches.append(pitch)
    return opening
  }
}

/// A writer that fails with `error`.
private struct Fails: Writer {
  let error: ChatGPTError

  init(_ error: ChatGPTError) {
    self.error = error
  }

  func open(_: String) throws -> Opening {
    throw error
  }
}
