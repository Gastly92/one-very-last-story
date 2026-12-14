import Foundation

/// An AI that narrates: given the turn so
/// far, it answers with words of the story
/// as they come, and calls the app's tools
/// (`Tools`) for rolls, changes and the
/// end of the turn. A provider's adapter
/// conforms; so does the scripted sample.
protocol NarratorModel: Sendable {
  func respond(
    _ context: TurnContext
  ) -> AsyncThrowingStream<
    ModelEvent, any Error
  >
}

/// The narrator a model makes. Each step is
/// one answer: its words are written as
/// they come, and its first tool call is the
/// step (anything after waits for the next
/// answer, which sees the saved result). An
/// answer with no call ends the turn,
/// keeping the scene and suggestions.
struct ModelNarrator: Narrator {
  let model: any NarratorModel

  func next(
    _ context: TurnContext
  ) async throws -> Step {
    let save = context.save
    let answer = model.respond(context)
    for try await event in answer {
      switch event {
      case .text(let words):
        await context.telling.write(words)
      case .call(let call):
        return try Tools.step(
          for: call, scene: save.scene
        )
      }
    }
    return .finish(
      Ending(
        text: [],
        suggestions: save.suggestions,
        scene: save.scene
      )
    )
  }
}

extension ModelNarrator {
  /// The scripted sample, written out a
  /// word at a time, `pace` apart.
  static func sample(
    pace: Duration = .milliseconds(25)
  ) -> Self {
    Self(model: SampleModel(pace: pace))
  }
}

/// The scripted sample as a model: it
/// writes a finished turn's text a word at
/// a time, then calls the tool for its step
/// (`Sample.step`), as a live model would.
struct SampleModel: NarratorModel {
  /// How long it waits before each event.
  let pace: Duration

  func respond(
    _ context: TurnContext
  ) -> AsyncThrowingStream<
    ModelEvent, any Error
  > {
    let events = Self.events(
      Sample.step(context)
    )
    return AsyncThrowingStream { answer in
      let task = Task {
        for event in events {
          try? await Task.sleep(for: pace)
          answer.yield(event)
        }
        answer.finish()
      }
      answer.onTermination = { _ in
        task.cancel()
      }
    }
  }

  /// What the model sends for `step`: a
  /// finished turn's words, then the call.
  static func events(
    _ step: Step
  ) -> [ModelEvent] {
    var text: [String] = []
    if case .finish(let ending) = step {
      text = words(ending.text)
    }
    let call = Tools.call(for: step)
    return text.map(ModelEvent.text)
      + [.call(call)]
  }

  /// `paragraphs` as a model streams them: a
  /// word at a time (with the space before
  /// it), a blank line between paragraphs.
  static func words(
    _ paragraphs: [String]
  ) -> [String] {
    paragraphs.joined(separator: "\n\n")
      .split(
        separator: " ",
        omittingEmptySubsequences: false
      )
      .enumerated()
      .map { $0 == 0 ? "\($1)" : " \($1)" }
  }
}
