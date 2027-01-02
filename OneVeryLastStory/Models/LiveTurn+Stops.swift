/// How long a silent turn is waited for: so
/// many looks at it, so far apart. Time the
/// app is asleep counts as one look.
struct Patience {
  var tick: Duration = .seconds(5)
  var ticks = 24
}

extension Save {
  /// Whether the unfinished turn was cut off
  /// as it was played: the app was closed. A
  /// question waits for the player, as does
  /// a turn that stopped, or was cut off
  /// too often.
  var isCutOff: Bool {
    guard let pending, !pending.isHalted,
      pending.question == nil
    else { return false }
    let cuts = mishaps.filter {
      $0.code == Mishap.cut
        && $0.turn == pending.id
    }
    return cuts.count < Mishap.cuts
  }
}

extension TurnRunner {
  /// Notes whether the unfinished turn in
  /// `campaign` stopped for good.
  func halt(
    _ campaign: Campaign,
    _ isHalted: Bool
  ) {
    guard var save = campaign.save,
      save.pending != nil
    else { return }
    save.pending?.isHalted = isHalted
    try? keep(save, in: campaign)
  }
}
