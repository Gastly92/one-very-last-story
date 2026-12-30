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

extension Save {
  /// What's left in every layer: how much
  /// more harm the character can take.
  var health: Int {
    layers.reduce(0) { $0 + $1.now }
  }

  /// Takes `amount` of harm, from the
  /// outermost layer in; what's past the
  /// last layer is lost.
  mutating func harm(_ amount: Int) {
    _ = lose(
      amount, over: Array(layers.indices)
    )
  }

  /// Takes `amount` off the layers at
  /// `slots`, one after another, and gives
  /// what each lost as changes; what's past
  /// the last of them is lost.
  mutating func lose(
    _ amount: Int,
    over slots: [Int]
  ) -> [Effect] {
    var left = amount
    var lost: [Effect] = []
    for slot in slots {
      let loss = min(left, layers[slot].now)
      guard loss > 0 else {
        continue
      }
      layers[slot].now -= loss
      left -= loss
      lost.append(
        .layer(
          .hurt(
            layer: layers[slot].name,
            amount: loss
          )
        )
      )
    }
    return lost
  }

  /// Mends `amount`, from the innermost
  /// layer out; what's past whole is lost.
  mutating func mend(_ amount: Int) {
    var left = amount
    for slot in layers.indices.reversed() {
      let layer = layers[slot]
      let gain = min(
        left, layer.full - layer.now
      )
      layers[slot].now += gain
      left -= gain
    }
  }

  mutating func apply(
    _ cover: Cover
  ) throws {
    switch cover {
    case let .gain(name, amount):
      try layer(name, Self.positive(amount))
    case .lose(let name):
      let slot = try shell(name)
      guard layers.count > 1 else {
        throw LedgerError.lastLayer(name)
      }
      layers.remove(at: slot)
    case let .hurt(name, amount):
      let slot = try shell(name)
      let loss = try Self.positive(amount)
      layers[slot].now -= min(
        loss, layers[slot].now
      )
    case let .heal(name, amount):
      let slot = try shell(name)
      let gain = try Self.positive(amount)
      let layer = layers[slot]
      layers[slot].now += min(
        gain, layer.full - layer.now
      )
    }
  }

  /// Where the layer named `name` is.
  private func shell(
    _ name: String
  ) throws -> Int {
    guard let slot = layers.slot(of: name)
    else {
      throw LedgerError.missing(name)
    }
    return slot
  }

  /// Makes the layer `name` larger by
  /// `amount`, with as much more in it; a
  /// new one goes on the outside, whole.
  private mutating func layer(
    _ name: String,
    _ amount: Int
  ) throws {
    if let slot = try? shell(name) {
      let room = Layer.ceiling
        - layers[slot].full
      let more = min(amount, room)
      layers[slot].full += more
      layers[slot].now += more
      return
    }
    let short = name.cut(
      to: Layer.nameLength
    )
    guard !short.isEmpty else {
      throw LedgerError.missing(name)
    }
    guard layers.count < Layer.most else {
      throw LedgerError.tooMany(short)
    }
    let size = min(amount, Layer.ceiling)
    layers.insert(Layer(short, size), at: 0)
  }
}
