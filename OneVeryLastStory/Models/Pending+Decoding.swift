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
  /// 0.11.0 gave others sheets, before
  /// 0.12.0 had a way back, before 0.14.0
  /// had places, or before 0.18.1 noted what
  /// was given and whether it had stopped.
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    id = try keys.need(.id)
    start = try keys.need(.start)
    message = try keys.need(.message)
    rolls = try keys.need(.rolls)
    stages = try keys.need(.stages)
    told = try keys.maybe(.told) ?? []
    draft = try keys.maybe(.draft)
    question = try keys.maybe(.question)
    answers = try keys.maybe(.answers) ?? []
    corrected = try keys.maybe(.corrected)
      ?? false
    refused = try keys.maybe(.refused) ?? []
    waited = try keys.maybe(.waited)
      ?? Wait()
    fixed = try keys.maybe(.fixed) ?? false
    revised = try keys.maybe(.revised)
    minutes = try keys.maybe(.minutes) ?? 0
    guarded = try keys.maybe(.guarded)
    sighted = try keys.maybe(.sighted)
    toll = try keys.maybe(.toll)
    made = try keys.maybe(.made) ?? []
    wards = try keys.maybe(.wards) ?? []
    way = try keys.maybe(.way)
    sprung = try keys.maybe(.sprung) ?? []
    strayed = try keys.maybe(.strayed)
    jest = try keys.maybe(.jest)
    paid = try keys.maybe(.paid) ?? []
    isHalted = try keys.maybe(.isHalted)
      ?? false
  }
}
