/// The story's memory, as each request to
/// the narrator carries it: older turns by
/// their summaries (`Entry.gist`), and the
/// journal (`Save.journal`). The whole
/// story is never sent, and what's sent of
/// its past is bounded, so a turn's cost
/// stops growing with the story.
extension ChatGPT {
  /// How many of the story's last turns
  /// each request carries in full.
  static let recent = 6
  /// How many of the story's last lines a
  /// request carried before 0.5.11. Turns
  /// from then have no summary, so those
  /// within this many lines still go in
  /// full.
  static let recap = 24
  /// The most characters of older turns'
  /// summaries and the journal a request
  /// carries, together.
  static let memory = 16_000
  /// The most of that the journal takes;
  /// summaries get what it leaves.
  static let journalShare = 6000

  /// `save`'s story before its unfinished
  /// turn, as each request carries it: how
  /// it opened, the summaries of its older
  /// turns (the newest that fit what the
  /// journal leaves of `memory`), and its
  /// last turns in full (`full`).
  static func story(_ save: Save) -> String {
    let count = full(save)
    let room = memory
      - journal(save.journal).count
    let old = fitting(
      save.log.dropLast(count)
        .compactMap(\.gist)
        .map { "- " + $0 },
      in: room
    )
    var parts = save.intro
    if !old.isEmpty {
      parts.append(
        ([earlier] + old)
          .joined(separator: "\n")
      )
    }
    parts += tail(save, count).story
      .map(\.text)
    if save.log.last?.mark?.lapse != nil {
      parts.append(unharmed)
    }
    return parts.joined(separator: "\n\n")
  }

  /// How many of `save`'s last turns go in
  /// full: `recent`, and the turns before
  /// them that have no summary (played
  /// before 0.5.11) while they all fit in
  /// `recap` lines, as they were sent
  /// then.
  static func full(_ save: Save) -> Int {
    let log = save.log
    var count = min(recent, log.count)
    while count < log.count,
      log[log.count - count - 1].gist == nil,
      tail(save, count + 1).story.count
        <= recap {
      count += 1
    }
    return count
  }

  /// `save`'s last `count` finished turns
  /// alone: no opening and no unfinished
  /// turn.
  private static func tail(
    _ save: Save,
    _ count: Int
  ) -> Save {
    var tail = save
    tail.pending = nil
    tail.intro = []
    tail.log = Array(save.log.suffix(count))
    return tail
  }

  /// Ends the story when its last turn's
  /// harm was dropped.
  static let unharmed = """
    (The app let go of the harm to the \
    character's side in that turn: it did \
    none.)
    """

  /// Heads the older turns' summaries.
  private static let earlier = """
    Earlier, in short:
    """

  /// The journal as each request carries
  /// it: the last entries noted that fit
  /// in `journalShare`, each with its kind
  /// and note.
  static func journal(
    _ entries: [Figure]
  ) -> String {
    let lines = entries.map {
      var kind = $0.kind.rawValue
      if let bond = $0.bond {
        kind += ", \(bond)"
      }
      return "\($0.name) (\(kind)): "
        + $0.note
    }
    return fitting(lines, in: journalShare)
      .joined(separator: "; ")
  }

  /// The last of `lines` that fit in
  /// `budget` characters (with two each
  /// for what joins them), in order.
  static func fitting(
    _ lines: [String],
    in budget: Int
  ) -> [String] {
    var left = budget
    var kept: [String] = []
    for line in lines.reversed() {
      left -= line.count + 2
      guard left >= 0 else {
        break
      }
      kept.insert(line, at: 0)
    }
    return kept
  }

  /// One journal entry's schema
  /// (`ToolFigure`), for `finish` and
  /// `correct`.
  static let figure = """
    {"type": "object", "properties": {
    "name": {"type": "string"},
    "kind": {"type": "string", "enum": [
    "person", "animal", "thing"]},
    "note": {"type": "string",
    "description": "who or what it is \
    and how things stand now, in a \
    sentence."},
    "bond": {"type": "string",
    "description": "for a person or \
    animal: what they are to the \
    character now, in a word or two \
    (stranger, acquaintance, friend, \
    rival, sworn enemy, lover)."}},
    "required": ["name", "kind", "note"]}
    """
}
