/// The story's memory, as each request to
/// the narrator carries it: older turns by
/// their summaries (`Entry.gist`), and the
/// journal (`Save.journal`). The whole
/// story is never sent, so a long one
/// costs no more a turn than a short one.
extension ChatGPT {
  /// How many of the story's last turns
  /// each request carries in full.
  static let recent = 6
  /// The most summaries of older turns a
  /// request carries (the newest ones).
  static let summaries = 150
  /// The most journal entries a request
  /// carries (the last noted ones).
  static let figures = 60

  /// `save`'s story before its unfinished
  /// turn, as each request carries it: how
  /// it opened, the summaries of its older
  /// turns, and its last `recent` turns in
  /// full. A turn from before 0.5.11 has
  /// no summary, so it's left out once
  /// it's old.
  static func story(_ save: Save) -> String {
    var tail = save
    tail.pending = nil
    tail.intro = []
    tail.log = Array(
      save.log.suffix(recent)
    )
    let old = save.log.dropLast(recent)
      .compactMap(\.gist)
      .suffix(summaries)
      .map { "- " + $0 }
    var parts = save.intro
    if !old.isEmpty {
      parts.append(
        ([earlier] + old)
          .joined(separator: "\n")
      )
    }
    parts += tail.story.map(\.text)
    return parts.joined(separator: "\n\n")
  }

  /// Heads the older turns' summaries.
  private static let earlier = """
    Earlier, in short:
    """

  /// The journal as each request carries
  /// it: the last `figures` entries noted,
  /// each with its kind and note.
  static func journal(
    _ entries: [Figure]
  ) -> String {
    let lines = entries.suffix(figures).map {
      let kind = $0.kind.rawValue
      return "\($0.name) (\(kind)): "
        + $0.note
    }
    return lines.joined(separator: "; ")
  }
}
