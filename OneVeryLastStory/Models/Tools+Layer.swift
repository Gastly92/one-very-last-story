extension Cover {
  /// The change's kind, as the tools
  /// write it.
  var kind: String {
    switch self {
    case .gain:
      "shield"
    case .lose:
      "shed"
    case .hurt:
      "hurt"
    case .heal:
      "heal"
    }
  }

  /// The layer it names.
  var name: String {
    switch self {
    case .gain(let layer, _),
      .hurt(let layer, _),
      .heal(let layer, _),
      .lose(let layer):
      layer
    }
  }

  /// How much, if it has an amount.
  var amount: Int? {
    switch self {
    case .gain(_, let amount),
      .hurt(_, let amount),
      .heal(_, let amount):
      amount
    case .lose:
      nil
    }
  }
}

extension ToolEffect {
  /// The layer named, or
  /// `ToolError.invalid` with none.
  func layered() throws -> String {
    guard let layer else {
      throw ToolError.invalid(kind)
    }
    return layer
  }

  /// `amount` of harm: to the layer named,
  /// or through them all.
  func harm(_ amount: Int) -> Effect {
    guard let layer else {
      return .hurt(amount)
    }
    return .layer(
      .hurt(layer: layer, amount: amount)
    )
  }

  /// `amount` mended: in the layer named,
  /// or through them all.
  func mending(_ amount: Int) -> Effect {
    guard let layer else {
      return .heal(amount)
    }
    return .layer(
      .heal(layer: layer, amount: amount)
    )
  }
}
