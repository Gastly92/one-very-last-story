/// What the Keeper adds to its reading for
/// what the turn ends on: how each foe hurt
/// meets it, the way back if it kills the
/// character, and where it left them.
struct Asides: Equatable, Sendable {
  var wards: [Ward] = []
  var way: Way?
  /// Where the turn left the character, if
  /// not where the app has them.
  var place: String?
}
