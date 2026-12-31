extension Pending {
  /// Reads a turn, including one 0.3.0
  /// saved before review existed (no draft,
  /// question, answers or correction yet),
  /// one saved before 0.5.0 wrote as it
  /// went (no words told), and one saved
  /// before 0.5.19 noted refused steps,
  /// before 0.7.0 timed the wait, before
  /// 0.7.5 kept what a correction changed,
  /// before 0.9.0 rolled harm, before
  /// 0.11.0 gave others sheets, or before
  /// 0.12.0 had a way back.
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
    told = try keys.decodeIfPresent(
      [String].self, forKey: .told
    ) ?? []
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
    refused = try keys.decodeIfPresent(
      [String].self, forKey: .refused
    ) ?? []
    waited = try keys.decodeIfPresent(
      Wait.self, forKey: .waited
    ) ?? Wait()
    fixed = try keys.decodeIfPresent(
      Bool.self, forKey: .fixed
    ) ?? false
    revised = try keys.maybe(.revised)
    minutes = try keys.maybe(.minutes) ?? 0
    guarded = try keys.maybe(.guarded)
    sighted = try keys.maybe(.sighted)
    toll = try keys.maybe(.toll)
    made = try keys.maybe(.made) ?? []
    wards = try keys.maybe(.wards) ?? []
    way = try keys.maybe(.way)
  }
}
