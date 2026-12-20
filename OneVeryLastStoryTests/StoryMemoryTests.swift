@testable import OneVeryLastStory
import XCTest

/// The story's memory: each turn's summary
/// and the journal of who and what the
/// character met, as the narrator gives
/// them, the save keeps them and each
/// request carries them.
@MainActor
final class StoryMemoryTests: XCTestCase {
  private let kit = TurnKit()
  private let mara = Figure(
    name: "Mara",
    kind: .person,
    note: "Keeps the inn."
  )
  private let soot = Figure(
    name: "Soot", kind: .animal, note: ""
  )

  /// A finished turn `number`, summed up
  /// unless `bare`.
  private func entry(
    _ number: Int,
    bare: Bool = false
  ) -> Entry {
    Entry(
      id: "\(number)",
      message: "Do \(number)",
      rolls: [],
      text: ["Told \(number)."],
      effects: [],
      gist: bare ? nil : "Sum \(number)."
    )
  }

  /// New names are added; a known one, in
  /// any case, takes the new kind and note
  /// (keeping its note if the new one is
  /// blank) and moves to the end.
  func testNoting() {
    let journal = [mara, soot].noting(
      [
        Figure(
          name: " mara ",
          kind: .thing,
          note: ""
        ),
        Figure(
          name: "  ", kind: .thing, note: "x"
        ),
        Figure(
          name: "Bell",
          kind: .thing,
          note: " Cracked. "
        ),
      ]
    )
    XCTAssertEqual(
      journal,
      [
        soot,
        Figure(
          name: "mara",
          kind: .thing,
          note: "Keeps the inn."
        ),
        Figure(
          name: "Bell",
          kind: .thing,
          note: "Cracked."
        ),
      ]
    )
    XCTAssertEqual(
      journal.map(\.id),
      ["Soot", "mara", "Bell"]
    )
  }

  /// Names, notes and the journal itself
  /// are cut to their limits.
  func testLimits() {
    let long = String(
      repeating: "a", count: 500
    )
    let cut = [Figure]().noting(
      [
        Figure(
          name: long,
          kind: .thing,
          note: long
        ),
      ]
    )
    XCTAssertEqual(
      cut.first?.name.count,
      Figure.nameLength
    )
    XCTAssertEqual(
      cut.first?.note.count,
      Figure.noteLength
    )
    let many = (0...Figure.most).map {
      Figure(
        name: "\($0)", kind: .thing, note: ""
      )
    }
    let kept = [Figure]().noting(many)
    XCTAssertEqual(kept.count, Figure.most)
    XCTAssertEqual(kept.first?.name, "1")
    XCTAssertEqual(
      long.brief?.count, Entry.gistLength
    )
    XCTAssertEqual(" Hi. ".brief, "Hi.")
    XCTAssertNil(" \n".brief)
  }

  /// The journal screen's groups: by kind,
  /// newest first, without empty kinds.
  func testGroups() {
    let bell = Figure(
      name: "Bell", kind: .person, note: ""
    )
    let groups = [mara, soot, bell].groups
    XCTAssertEqual(
      groups.map(\.id), ["person", "animal"]
    )
    XCTAssertEqual(
      groups.first?.figures, [bell, mara]
    )
    XCTAssertEqual(
      Figure.Kind.allCases.map(\.title),
      ["People", "Animals", "Things"]
    )
  }

  /// `finish` gives the summary and who
  /// was met; a kind the app doesn't know
  /// is a thing, and a note may be left
  /// out. The call for a step carries them
  /// back.
  func testFinishCall() throws {
    let call = ToolCall(
      name: "finish",
      arguments: Data(
        """
        {"suggestions": [], "summary": "S",
        "met": [{"name": "Mara",
        "kind": "person",
        "note": "Keeps the inn."},
        {"name": "Fog", "kind": "weather"}]}
        """.utf8
      )
    )
    let ending = Ending(
      text: [],
      suggestions: [],
      scene: 1,
      gist: "S",
      met: [
        mara,
        Figure(
          name: "Fog", kind: .thing, note: ""
        ),
      ]
    )
    XCTAssertEqual(
      try Tools.step(for: call, scene: 1),
      .finish(ending)
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(
          for: .finish(ending)
        ),
        scene: 0
      ),
      .finish(ending)
    )
  }

  /// A finished turn keeps its summary
  /// (trimmed) and notes who was met, and
  /// the save reads back the same.
  func testTurnKeepsMemory() async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator([
      .finish(
        Ending(
          text: ["You meet Mara."],
          suggestions: ["Go"],
          scene: 0,
          gist: " Met Mara. ",
          met: [mara]
        )
      ),
    ])
    try await kit.runner(narrator)
      .play("Enter the inn", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.log.last?.gist, "Met Mara."
    )
    XCTAssertEqual(save.journal, [mara])
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
  }

  /// A request carries how the story
  /// opened, the older turns' summaries
  /// (not their text) and the last turns
  /// in full; a short story has no
  /// summaries.
  func testStory() {
    var save = Save.start()
    save.log = [
      entry(0), entry(1, bare: true),
    ]
    XCTAssertFalse(
      ChatGPT.story(save).contains("Sum")
    )
    save.log += (2..<8).map { entry($0) }
    let story = ChatGPT.story(save)
    let opening = save.intro.joined()
    XCTAssertTrue(story.hasPrefix(opening))
    XCTAssertTrue(
      story.contains(
        "Earlier, in short:\n"
          + "- Sum 0.\n\nDo 2"
      )
    )
    XCTAssertFalse(story.contains("Told 1."))
    XCTAssertTrue(story.hasSuffix("Told 7."))
  }

  /// A request carries the journal's last
  /// entries, each with its kind and note.
  func testJournal() {
    XCTAssertEqual(
      ChatGPT.journal([mara, soot]),
      "Mara (person): Keeps the inn.; "
        + "Soot (animal): "
    )
    let many = (0...ChatGPT.figures).map {
      Figure(
        name: "n\($0)",
        kind: .thing,
        note: ""
      )
    }
    let sent = ChatGPT.journal(many)
    XCTAssertFalse(sent.contains("n0 "))
    XCTAssertTrue(sent.contains("n1 "))
    var save = Save.start()
    save.journal = [mara]
    let pending = Pending(
      id: "t", start: 0, message: "Wait"
    )
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: pending,
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains(
        "The journal: Mara (person): Keeps"
      )
    )
  }
}
