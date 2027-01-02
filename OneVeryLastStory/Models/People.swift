/// Someone the story brings in who isn't
/// with the character (since 0.11.0): a
/// foe, a stranger who matters, or a crowd
/// as one. The narrator says who and how
/// many; the Keeper makes the sheet
/// (`Casting`).
struct Newcomer: Codable, Equatable,
  Sendable {
  /// The longest note kept, in characters.
  static let noteLength = 200

  let name: String
  var count = 1
  /// Who they are, in a few words.
  var note = ""

  /// The sheet as it starts: nothing on it
  /// yet. `nil` without a name.
  var sheet: Companion? {
    let short = name.cut(
      to: Companion.nameLength
    )
    guard !short.isEmpty else {
      return nil
    }
    var made = Companion(
      name: short, items: []
    )
    made.count = count.held(
      to: 1...Companion.crowd
    )
    made.note = note.cut(
      to: Self.noteLength
    )
    return made
  }
}

extension Companion {
  /// The most in one crowd.
  static let crowd = 999

  /// Whether the Keeper has made their
  /// sheet: everyone has a layer then, and
  /// the last is never lost.
  var isMade: Bool { !layers.isEmpty }

  /// Whether they're out of the fight:
  /// nothing left in any layer.
  var isDown: Bool {
    isMade && layers.left == 0
  }

  /// How many of a crowd still stand: its
  /// layers are for all of it, so by the
  /// share left in them, rounded up.
  var standing: Int {
    let full = layers.reduce(0) {
      $0 + $1.full
    }
    guard full > 0 else {
      return count
    }
    return (count * layers.left + full - 1)
      / full
  }

  /// The name as a heading, with how many
  /// still stand if they're a crowd, e.g.
  /// "Hounds: 3 of 4".
  var title: String {
    guard count > 1 else {
      return name
    }
    return String(localized: """
      \(name): \(standing) of \(count)
      """)
  }

  /// Puts what the Keeper made on their
  /// sheet, unless it's made already. What
  /// the story told of them stands: a thing
  /// or a skill they have stays as it is.
  mutating func fill(from made: Self) {
    guard !isMade else {
      return
    }
    layers = made.layers
    for trait in made.traits
    where traits.named(trait.name) == nil {
      _ = try? apply(.learn(trait))
    }
    for stack in made.items
    where !items.contains(where: {
      $0.item.lowercased()
        == stack.item.lowercased()
    }) {
      items.append(stack)
    }
    secrets = made.secrets.filter { secret in
      !items.contains {
        $0.item.folded
          == secret.stack.item.folded
      }
    }
  }
}

extension Pending {
  /// Whom the story brought in, by key.
  var met: [String] {
    effects.compactMap {
      if case .enter(let one) = $0 {
        one.sheet?.key
      } else {
        nil
      }
    }
  }
}

extension Save {
  /// The most kept who aren't with the
  /// character, here or gone: past it, the
  /// first to have gone is let go.
  static let known = 24

  /// Those here who aren't with the
  /// character.
  var here: [Companion] {
    others.filter { !$0.isAway }
  }

  /// Those here, or with the character,
  /// whose sheets are still to be made.
  var unmade: [Companion] {
    (party + here).filter { !$0.isMade }
  }

  /// Whether `who` is with the character.
  func isAlly(_ who: String) -> Bool {
    member(who) != nil
  }

  /// The sheet of `who`, with the
  /// character or not.
  func person(
    _ who: String
  ) -> Companion? {
    seat(of: who).map { self[keyPath: $0] }
  }

  /// The layers of `who`; the character's
  /// with no one named.
  func layers(of who: String?) -> [Layer] {
    guard let who else {
      return layers
    }
    return person(who)?.layers ?? []
  }

  /// Where the sheet of `who` is.
  func seat(
    of who: String
  ) -> WritableKeyPath<Self, Companion>? {
    if let slot = member(who) {
      return \.party[slot]
    }
    let key = who.lowercased()
    return others
      .firstIndex { $0.key == key }
      .map { \.others[$0] }
  }

  /// Where the sheet of `who` is, or why
  /// the ledger refuses.
  func seated(
    _ who: String
  ) throws -> WritableKeyPath<
    Self, Companion
  > {
    guard let seat = seat(of: who) else {
      throw LedgerError.missing(who)
    }
    return seat
  }

  /// Takes `amount` off the layers of `who`
  /// (`nil`: the character's) at `slots`,
  /// and gives what each lost as changes.
  mutating func strike(
    _ who: String?,
    _ amount: Int,
    over slots: [Int]
  ) -> [Effect] {
    guard let who else {
      return lose(amount, over: slots)
    }
    guard let seat = seat(of: who) else {
      return []
    }
    return self[keyPath: seat].layers
      .lose(amount, over: slots)
      .map { .ally(who, .layer($0)) }
  }

  /// Brings in `newcomer`: someone who left
  /// comes back as they were, and one who's
  /// here, or with the character, stays so.
  mutating func enter(
    _ newcomer: Newcomer
  ) throws {
    guard let sheet = newcomer.sheet else {
      throw LedgerError.missing(
        newcomer.name
      )
    }
    if isAlly(sheet.name) {
      return
    }
    try checkSomeone(sheet.name)
    var arrival = sheet
    let key = sheet.key
    if let slot = others.firstIndex(
      where: { $0.key == key }
    ) {
      guard others[slot].isAway else {
        return
      }
      arrival = others.remove(at: slot)
      arrival.isAway = false
      arrival.haunt = nil
    }
    guard here.count < Companion.most else {
      throw LedgerError.tooMany(sheet.name)
    }
    others.append(arrival)
    forget()
  }

  /// Sends `who` away, from the party or
  /// the scene. Their sheet is kept, for
  /// when they're met again, if there's
  /// anything on it.
  mutating func depart(
    _ who: String
  ) throws {
    let seat = try seated(who)
    var gone = self[keyPath: seat]
    gone.isAway = true
    gone.haunt = nil
    party.removeAll { $0.key == gone.key }
    others.removeAll { $0.key == gone.key }
    let blank = !gone.isMade
      && gone.items.isEmpty
      && gone.traits.isEmpty
    if !blank {
      others.append(gone)
      forget()
    }
  }

  /// Lets go of the first who left, past
  /// the most kept.
  /// Never one the player had who died.
  private mutating func forget() {
    while others.count > Self.known,
      let slot = others.firstIndex(
        where: {
          $0.isAway && !isFallen($0.name)
        }
      ) {
      others.remove(at: slot)
    }
  }
}
