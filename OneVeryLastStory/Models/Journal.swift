import Foundation

/// Someone or something the character met:
/// a person, an animal or an important
/// thing, with the narrator's short note
/// on it. The journal (`Save.journal`)
/// keeps them, and every turn reminds the
/// narrator of them.
struct Figure: Codable, Equatable,
  Identifiable, Sendable {
  enum Kind: String, Codable, CaseIterable,
    Sendable {
    case person, animal, thing

    /// The journal's heading for these.
    var title: String {
      switch self {
      case .person:
        String(localized: "People")
      case .animal:
        String(localized: "Animals")
      case .thing:
        String(localized: "Things")
      }
    }
  }

  /// The longest name and note kept, in
  /// characters, and the most entries: a
  /// model writes them, so they're
  /// bounded.
  static let nameLength = 80
  static let noteLength = 300
  static let bondLength = 40
  static let most = 200

  let name: String
  var kind: Kind
  /// Who or what it is, and how things
  /// stand, as the narrator last put it.
  var note: String
  /// What they are to the character
  /// (since 0.6.0): a rival, a friend, a
  /// sworn enemy, as the narrator last
  /// put it; `nil` if it never said.
  var bond: String?

  var id: String { name }

  /// What entries match by: the name,
  /// whatever its case.
  var key: String { name.lowercased() }

  /// The entry as kept: trimmed, and cut
  /// to the lengths above. `nil` without a
  /// name.
  var kept: Self? {
    let short = Self.cut(
      name, to: Self.nameLength
    )
    guard !short.isEmpty else {
      return nil
    }
    let tie = Self.cut(
      bond ?? "", to: Self.bondLength
    )
    return Self(
      name: short,
      kind: kind,
      note: Self.cut(
        note, to: Self.noteLength
      ),
      bond: tie.isEmpty ? nil : tie
    )
  }

  private static func cut(
    _ text: String,
    to length: Int
  ) -> String {
    let trimmed = text.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    return String(trimmed.prefix(length))
  }
}

/// One kind's entries, for the journal
/// screen.
struct FigureGroup: Identifiable {
  let kind: Figure.Kind
  let figures: [Figure]

  var id: String { kind.rawValue }
}

extension [Figure] {
  /// The journal with `met` noted: a new
  /// name is added, and a known one (in
  /// any case) takes the new kind and
  /// note, keeping its own note or bond
  /// if the new one is blank. Each noted
  /// entry
  /// moves to the end, so the newest
  /// `Figure.most` are the ones kept.
  func noting(_ met: [Figure]) -> Self {
    var journal = self
    for figure in met.compactMap(\.kept) {
      var entry = figure
      let known = journal.firstIndex {
        $0.key == figure.key
      }
      if let known {
        let old = journal.remove(at: known)
        if entry.note.isEmpty {
          entry.note = old.note
        }
        entry.bond = entry.bond
          ?? old.bond
      }
      journal.append(entry)
    }
    return Array(
      journal.suffix(Figure.most)
    )
  }

  /// The entries by kind, newest first,
  /// leaving out kinds with none.
  var groups: [FigureGroup] {
    Figure.Kind.allCases.compactMap { kind in
      let found = filter { $0.kind == kind }
      guard !found.isEmpty else {
        return nil
      }
      return FigureGroup(
        kind: kind,
        figures: found.reversed()
      )
    }
  }
}

extension String {
  /// A turn's summary as kept: trimmed and
  /// cut to `Entry.gistLength`. `nil` if
  /// blank.
  var brief: String? {
    let text = trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    guard !text.isEmpty else {
      return nil
    }
    return String(
      text.prefix(Entry.gistLength)
    )
  }
}
