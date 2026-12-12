extension Pending {
  /// Reads a turn, including one 0.3.0
  /// saved before review existed (no draft,
  /// question, answers or correction yet).
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    id = try keys.decode(
      String.self, forKey: .id
    )
    start = try keys.decode(
      Int.self, forKey: .start
    )
    message = try keys.decode(
      String.self, forKey: .message
    )
    rolls = try keys.decode(
      [Roll].self, forKey: .rolls
    )
    stages = try keys.decode(
      [Stage].self, forKey: .stages
    )
    draft = try keys.decodeIfPresent(
      Ending.self, forKey: .draft
    )
    question = try keys.decodeIfPresent(
      String.self, forKey: .question
    )
    answers = try keys.decodeIfPresent(
      [String].self, forKey: .answers
    ) ?? []
    corrected = try keys.decodeIfPresent(
      Bool.self, forKey: .corrected
    ) ?? false
  }
}
