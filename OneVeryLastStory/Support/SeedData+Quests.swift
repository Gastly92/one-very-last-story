/// The seeded character's quests. Names and
/// words stand for what an AI wrote
/// (`LocalizationTests` lets them through).
extension SeedData {
  static func plot(at clock: Int) -> Plot {
    var bell = quest("The midnight bell", [
      """
      The innkeeper asks who rings it \
      since the priest left.
      """,
      "There are fresh steps on the stair.",
    ])
    bell.giver = "The innkeeper"
    bell.isHeard = true
    bell.span = Quest.Span(
      from: clock + 3 * 60,
      until: clock + 5 * 60,
      isKnown: true
    )
    return Plot(quests: [
      quest(
        "A lost goat",
        ["It was in the chapel all along."],
        .done
      ),
      quest(
        "The card game",
        ["A seat is free at the back."],
        .dropped
      ),
      quest(
        "The ferry",
        ["It left for the far shore."],
        .over
      ),
      bell,
    ])
  }

  private static func quest(
    _ name: String,
    _ notes: [String],
    _ stage: Quest.Stage = .active
  ) -> Quest {
    var made = Quest(name: name, truth: "")
    made.notes = notes
    made.stage = stage
    made.taken = 0
    return made
  }
}
