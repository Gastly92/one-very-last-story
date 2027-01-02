/// Reading what a save holds.
extension KeyedDecodingContainer {
  /// What's saved under `key`, in every
  /// save.
  func need<Kept: Decodable>(
    _ key: Key
  ) throws -> Kept {
    try decode(Kept.self, forKey: key)
  }

  /// What's saved under `key`, or `nil` in a
  /// save from before it was kept.
  func maybe<Kept: Decodable>(
    _ key: Key
  ) throws -> Kept? {
    try decodeIfPresent(
      Kept.self, forKey: key
    )
  }
}
