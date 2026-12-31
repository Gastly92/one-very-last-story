/// What the player chooses once their
/// character died (since 0.12.0).
enum Path: Hashable, Sendable {
  /// Walk the way back themselves.
  case walk
  /// Look for it as someone who was with
  /// them.
  case seek(String)
  /// Go on as someone else: the death
  /// stands.
  case follow(String)
  /// The story ends here.
  case end

  /// Its button's words, next to the ones it
  /// comes under.
  var label: String {
    switch self {
    case .walk:
      String(localized: "Walk the way back")
    case .seek(let who):
      String(localized: "As \(who)")
    case .follow(let who):
      who
    case .end:
      String(localized: "End it")
    }
  }
}

/// What's open to the player once their
/// character died: the story waits for them.
struct Crossroads: Equatable {
  let name: String
  /// The way back the judge allowed, if
  /// there's anyone to try it.
  var way: Way?
  /// Whom they can look for it as.
  var seekers: [Companion] = []
  /// Whom they can go on as: those with
  /// them first, the one who did it
  /// included.
  let heirs: [Companion]

  /// The ways to try the way back.
  var tries: [Path] {
    way?.isWalked == true
      ? [.walk]
      : seekers.map { .seek($0.name) }
  }

  var follows: [Path] {
    heirs.map { .follow($0.name) }
  }

  /// Whether there's anything to choose but
  /// the end.
  var isOpen: Bool {
    way != nil || !heirs.isEmpty
  }

  init(
    _ one: Fallen,
    party: [Companion],
    others: [Companion]
  ) {
    name = one.name
    // Those here before those met earlier.
    heirs = party
      + others.filter { !$0.isAway }
      + others.filter(\.isAway)
    guard let open = one.way,
      open.isWalked || !party.isEmpty
    else { return }
    way = open
    seekers = open.isWalked ? [] : party
  }

  /// Whether `path` is one of them.
  func has(_ path: Path) -> Bool {
    path == .end
      || (tries + follows).contains(path)
  }

  /// `path` as the player's next turn says
  /// it.
  func message(for path: Path) -> String? {
    switch path {
    case .walk:
      path.label
    case .seek(let who):
      String(localized: """
        As \(who), look for a way to bring \
        \(name) back
        """)
    case .follow(let who):
      String(localized: "Go on as \(who)")
    case .end:
      nil
    }
  }
}
