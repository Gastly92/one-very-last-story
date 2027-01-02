/// A finished turn.
struct Entry: Codable, Equatable, Sendable {
  let id: String
  /// What the player did.
  let message: String
  let rolls: [Roll]
  /// The narration, a paragraph each.
  let text: [String]
  /// What changed, as committed.
  var effects: [Effect]
  /// The narrator's short summary of the
  /// turn (since 0.5.11): what the story
  /// must remember of it once the turn is
  /// too old to send in full.
  var gist: String?
  /// How the turn's review went (since
  /// 0.7.0); `nil` on turns from before.
  var mark: Mark?
  /// The harm rolled at its end (since
  /// 0.9.0; `nil` with none).
  var hits: [Hit]?
  /// Who was out of the fight by its end
  /// (since 0.19.0; `nil` with no one).
  var downed: [Downed]?

  /// The longest summary kept, in
  /// characters.
  static let gistLength = 400
}
