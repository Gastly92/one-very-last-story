import Foundation

/// A layer of what keeps the character in
/// the fight (since 0.6.0, in place of
/// health): armor, a ward, their own
/// grit, whatever the story names. Harm
/// comes off the one that meets it, then
/// the ones under it; with nothing left in
/// any, the judge rules on the character's
/// life (`Fate`).
struct Layer: Codable, Equatable, Sendable,
  Identifiable {
  /// The longest name kept, in characters.
  static let nameLength = 40
  /// The most layers a character has.
  static let most = 6
  /// The most a layer holds.
  static let ceiling = 100

  var name: String
  var now: Int
  var full: Int

  var id: String { name }

  /// E.g. "3 of 4".
  var label: String {
    String(localized: "\(now) of \(full)")
  }

  /// A new, whole layer.
  init(_ name: String, _ size: Int) {
    self.name = name
    now = size
    full = size
  }
}

/// A change to the character's layers:
/// one gained (or made larger) or lost for
/// good, or harm and mending that go to
/// the layer named.
enum Cover: Codable, Equatable, Sendable {
  case gain(layer: String, amount: Int)
  case lose(layer: String)
  case hurt(layer: String, amount: Int)
  case heal(layer: String, amount: Int)

  /// What the change did, e.g. "Mail −2".
  var receipt: String {
    switch self {
    case let .gain(layer, amount):
      String(localized: """
        \(layer) +\(amount) layer
        """)
    case .lose(let layer):
      String(localized: "\(layer) lost")
    case let .hurt(layer, amount):
      String(
        localized: "\(layer) −\(amount)"
      )
    case let .heal(layer, amount):
      String(
        localized: "\(layer) +\(amount)"
      )
    }
  }

  /// Whether it's a layer gained or lost,
  /// not harm or mending.
  var reshapes: Bool {
    switch self {
    case .gain, .lose:
      true
    case .hurt, .heal:
      false
    }
  }

  /// Whether it's a layer gained.
  var isGain: Bool {
    if case .gain = self {
      return true
    }
    return false
  }
}

extension [Layer] {
  /// The name of the one a model called
  /// `name`, or that, if there's none.
  func proper(_ name: String) -> String {
    slot(of: name).map { self[$0].name }
      ?? name.cut(to: Layer.nameLength)
  }

  /// Where the one named `name` is, in any
  /// case.
  func slot(of name: String) -> Int? {
    let key = name
      .cut(to: Layer.nameLength)
      .lowercased()
    return firstIndex {
      $0.name.lowercased() == key
    }
  }
}

extension [Layer] {
  /// What's left in every layer: how much
  /// more harm they can take.
  var left: Int {
    reduce(0) { $0 + $1.now }
  }

  /// Takes `amount` off the layers at
  /// `slots`, one after another, and gives
  /// what each lost; what's past the last
  /// of them is lost.
  mutating func lose(
    _ amount: Int,
    over slots: [Int]
  ) -> [Cover] {
    var rest = amount
    var lost: [Cover] = []
    for slot in slots {
      let loss = Swift.min(
        rest, self[slot].now
      )
      guard loss > 0 else {
        continue
      }
      self[slot].now -= loss
      rest -= loss
      lost.append(
        .hurt(
          layer: self[slot].name,
          amount: loss
        )
      )
    }
    return lost
  }

  /// Mends `amount`, from the innermost
  /// layer out; what's past whole is lost.
  mutating func mend(_ amount: Int) {
    var rest = amount
    for slot in indices.reversed() {
      let layer = self[slot]
      let gain = Swift.min(
        rest, layer.full - layer.now
      )
      self[slot].now += gain
      rest -= gain
    }
  }

  mutating func apply(
    _ cover: Cover
  ) throws {
    switch cover {
    case let .gain(name, amount):
      try gain(name, Save.positive(amount))
    case .lose(let name):
      let slot = try shell(name)
      guard count > 1 else {
        throw LedgerError.lastLayer(name)
      }
      remove(at: slot)
    case let .hurt(name, amount):
      let slot = try shell(name)
      let loss = try Save.positive(amount)
      self[slot].now -= Swift.min(
        loss, self[slot].now
      )
    case let .heal(name, amount):
      let slot = try shell(name)
      let gain = try Save.positive(amount)
      let layer = self[slot]
      self[slot].now += Swift.min(
        gain, layer.full - layer.now
      )
    }
  }

  /// Where the layer named `name` is.
  private func shell(
    _ name: String
  ) throws -> Int {
    guard let slot = slot(of: name) else {
      throw LedgerError.missing(name)
    }
    return slot
  }

  /// Makes the layer `name` larger by
  /// `amount`, with as much more in it; a
  /// new one goes on the outside, whole.
  private mutating func gain(
    _ name: String,
    _ amount: Int
  ) throws {
    if let slot = slot(of: name) {
      let room = Layer.ceiling
        - self[slot].full
      let more = Swift.min(amount, room)
      self[slot].full += more
      self[slot].now += more
      return
    }
    let short = name.cut(
      to: Layer.nameLength
    )
    guard !short.isEmpty else {
      throw LedgerError.missing(name)
    }
    guard count < Layer.most else {
      throw LedgerError.tooMany(short)
    }
    let size = Swift.min(
      amount, Layer.ceiling
    )
    insert(Layer(short, size), at: 0)
  }
}

extension Save {
  /// What's left in every layer of the
  /// character's.
  var health: Int { layers.left }

  /// Takes `amount` of harm, from the
  /// outermost layer in; what's past the
  /// last layer is lost.
  mutating func harm(_ amount: Int) {
    _ = lose(
      amount, over: Array(layers.indices)
    )
  }

  /// Takes `amount` off the character's
  /// layers at `slots`, and gives what each
  /// lost as changes.
  mutating func lose(
    _ amount: Int,
    over slots: [Int]
  ) -> [Effect] {
    layers.lose(amount, over: slots)
      .map(Effect.layer)
  }
}
