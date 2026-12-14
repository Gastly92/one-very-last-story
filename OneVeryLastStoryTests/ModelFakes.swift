@testable import OneVeryLastStory
import XCTest

/// A model that can't be reached.
struct ModelDown: Error, Equatable {}

/// What a scripted model does next.
enum Cue: Sendable {
  /// Sends this.
  case say(ModelEvent)
  /// Waits until the test opens the gate.
  case hold(Gate)
  /// Fails the answer (`ModelDown`).
  case fail
  /// Ends the answer with no call.
  case end

  /// The call asking for `step`.
  static func call(_ step: Step) -> Self {
    .say(.call(Tools.call(for: step)))
  }

  /// Words of the story.
  static func text(_ words: String) -> Self {
    .say(.text(words))
  }

  /// A call to `name` with `json`.
  static func raw(
    _ name: String,
    _ json: String
  ) -> Self {
    .say(
      .call(
        ToolCall(
          name: name,
          arguments: Data(json.utf8)
        )
      )
    )
  }
}

/// The cues every answer takes in turn. An
/// answer ends at a call (what's after
/// waits for the next answer) or `end`.
actor Script {
  private var cues: [Cue]

  init(_ cues: [Cue]) {
    self.cues = cues
  }

  /// The answer's next event, or `nil` at
  /// its end.
  func next() async throws -> ModelEvent? {
    while !cues.isEmpty {
      switch cues.removeFirst() {
      case .say(let event):
        return event
      case .hold(let gate):
        await gate.pass()
      case .fail:
        throw ModelDown()
      case .end:
        return nil
      }
    }
    return nil
  }
}

/// Answers from a script, an event at a
/// time as the narrator asks for it, so a
/// held answer has had all it sent before
/// read.
struct ScriptModel: NarratorModel {
  let script: Script

  init(_ cues: [Cue]) {
    script = Script(cues)
  }

  func respond(
    _: TurnContext
  ) -> AsyncThrowingStream<
    ModelEvent, any Error
  > {
    AsyncThrowingStream {
      try await script.next()
    }
  }
}

extension TurnKit {
  /// A runner whose model answers `cues`,
  /// writing to `telling`.
  @MainActor
  func runner(
    _ cues: [Cue],
    telling: Telling = Telling(),
    die: FakeDie = FakeDie([])
  ) -> TurnRunner {
    let model = ScriptModel(cues)
    var made = runner(
      ModelNarrator(model: model), die
    )
    made.telling = telling
    return made
  }
}

extension Save {
  /// The story's lines after the player's
  /// last `message`, leaving out what a
  /// finished turn changed.
  func told(
    after message: String
  ) throws -> [String] {
    let lines = story.map(\.text)
    let start = try XCTUnwrap(
      lines.lastIndex(of: message)
    )
    var changes = 0
    if pending == nil {
      changes = log.last?.effects.count ?? 0
    }
    return Array(
      lines[(start + 1)...]
        .dropLast(changes)
    )
  }

  /// The summary of the last roll, saved
  /// or pending.
  func lastRoll() throws -> String {
    let rolls = pending?.rolls
      ?? log.last?.rolls
    return try XCTUnwrap(rolls?.last)
      .summary
  }
}
