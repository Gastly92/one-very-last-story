import Foundation

/// What a surprise adventure starts from:
/// a kind of story, a place, a character
/// and a trouble, each drawn by the app.
/// Left to itself the writer invents much
/// the same adventure every time (it has
/// nothing random to start from), so the
/// app rolls for it.
struct Spark: Codable, Equatable,
  Sendable {
  /// Words to translate: they're shown with
  /// the story (`Pitch`).
  typealias Words = String.LocalizationValue

  let kind: String
  let place: String
  let hero: String
  let trouble: String

  /// One of each, at the index `pick`
  /// gives for a list's count (any, unless
  /// a test says which).
  init(
    pick: (Int) -> Int = {
      Int.random(in: 0..<$0)
    }
  ) {
    kind = Self.one(
      of: Self.kinds, pick
    )
    place = Self.one(
      of: Self.places, pick
    )
    hero = Self.one(
      of: Self.heroes, pick
    )
    trouble = Self.one(
      of: Self.troubles, pick
    )
  }

  /// One of `list`, in the app's language.
  private static func one(
    of list: [Words],
    _ pick: (Int) -> Int
  ) -> String {
    String(localized: list[pick(list.count)])
  }

  static let kinds: [Words] = [
    "a heist",
    "a ghost story",
    "a murder mystery",
    "a survival story",
    "a comedy of errors",
    "a war story",
    "a romance",
    "a western",
    "a spy thriller",
    "a fairy tale",
    "a sea voyage",
    "a courtroom drama",
    "a monster hunt",
    "a road trip",
    "a court intrigue",
    "a horror story",
    "an underdog sports story",
    "a pilgrimage",
    "a rescue",
    "a revenge story",
    "a first-contact story",
    "a slice of life",
    "a disaster story",
    "an expedition",
  ]

  static let places: [Words] = [
    "in a desert caravan town",
    "on a generation starship",
    "in a 1920s jazz city",
    "in a flooded megacity",
    "in a bronze-age river kingdom",
    "on a floating market",
    "in a mountain monastery",
    "in a frontier mining camp",
    "in a medieval plague year",
    "in a present-day small town",
    "under the polar ice",
    "in a jungle of ruined temples",
    "on a traveling circus train",
    "on a dwarven deep road",
    "in a cyberpunk night market",
    "on a pirate archipelago",
    "in a walled city of mages",
    "on the steppe among horse clans",
    "in a Victorian hospital",
    "in a grand hotel's kitchens",
    "on a half-terraformed moon",
    "in a dream that keeps shifting",
    "in a farm commune after the fall",
    "in a samurai-era castle town",
    "in a deep-sea research habitat",
    "in a giant's abandoned house",
    "in a stone-age valley",
    "in a suburban high school",
    "on an orbital shipyard",
    "in a swamp of talking animals",
  ]

  static let heroes: [Words] = [
    "a disgraced cook",
    "a young cartographer",
    "an ageing prizefighter",
    "a runaway heir",
    "a field medic",
    "a debt collector",
    "a midwife",
    "a rookie detective",
    "a smuggler pilot",
    "a retired general",
    "a street musician",
    "an apprentice alchemist",
    "a shepherd",
    "a translator",
    "a gravedigger",
    "a robot gardener",
    "a tax inspector",
    "a stage magician",
    "a goblin locksmith",
    "a war orphan",
    "a nun with a past",
    "a beekeeper",
    "a deep-sea diver",
    "a failed poet",
    "a stable hand",
    "a ship's cat",
    "a junior diplomat",
    "a bounty hunter",
    "a village witch",
    "a night-shift janitor",
  ]

  static let troubles: [Words] = [
    "a wedding that must not happen",
    "a debt due at dawn",
    "a stranger with their face",
    "a map drawn wrong on purpose",
    "a rival who was once a friend",
    "a storm three days away",
    "a missing child",
    "a stolen recipe",
    "an order they cannot obey",
    "a cure that costs too much",
    "a letter meant for someone else",
    "a creature that follows them",
    "a bet they cannot afford to lose",
    "a festival about to go wrong",
    "a border about to close",
    "a death nobody is mourning",
    "a machine that has woken",
    "a promise made to the dead",
    "an inheritance with a catch",
    "a false accusation",
    "a door that should stay shut",
    "a friend who has stopped writing",
    "a job that pays far too well",
    "a harvest that has failed",
  ]
}
