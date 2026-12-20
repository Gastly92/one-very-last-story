extension ToolEffect {
  /// `describe`: `item`'s details, as
  /// kept; `ToolError.invalid` if it sets
  /// none.
  func described(
    _ item: String
  ) throws -> Effect {
    let detail = Detail(
      note: note,
      weight: weight,
      holds: holds
    ).kept
    guard !detail.isEmpty else {
      throw ToolError.invalid(kind)
    }
    return .detail(item: item, detail)
  }

  /// `limit`: what the character can
  /// carry, given as `weight`.
  func capped() throws -> Effect {
    guard let weight else {
      throw ToolError.invalid(kind)
    }
    return .limit(weight)
  }
}
