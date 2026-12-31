/// What the judge sees when the narrator
/// has the player's plan end a foe outright
/// and the Keeper read a defense (since
/// 0.11.0).
struct Claim: Sendable {
  let save: Save
  let message: String
  let text: [String]
  let target: Target
}

extension ReviewRequest {
  /// Why `review` can't be used as it is:
  /// it leaves a foe without a defense, or
  /// with one they can't have, or it tells
  /// more than it may (`tells`).
  func problem(
    with review: Review
  ) -> String? {
    if tells(review) {
      return """
        the review: it said more than it may
        """
    }
    guard case let .changes(
      _, _, _, asides
    ) = review
    else { return nil }
    return foes
      .problem(with: asides.wards)
      .map { "the review: \($0)" }
  }
}

extension TurnRunner {
  /// `draft` once it's settled whether each
  /// blow meant to end a foe outright does:
  /// the Keeper agrees that they had no
  /// defense, by a layer they have (an
  /// answer that can't be used agrees to
  /// nothing), or the judge says. If neither
  /// does, the blow rolls its spare die.
  func contested(
    _ draft: Ending,
    of pending: inout Pending,
    _ save: Save
  ) async throws -> Ending {
    let sheet = try save.applying(
      pending.effects
    )
    var ending = draft
    let finals = draft.targets(
      on: sheet, allied: false
    )
    .filter(\.isFinal)
    for target in finals {
      let met = pending.wards.of(target.who)
      let agreed = met?.answer == .through
        && target.layers
          .flaw(met?.layer ?? "") == nil
      let ends = agreed
        ? true
        : try await finished(
          Claim(
            save: save,
            message: pending.message,
            text: draft.text,
            target: target
          ),
          &pending
        )
      if ends {
        pending.open(target)
      } else {
        ending.strikes = ending.strikes?
          .map {
            $0.who == target.who
              ? $0.spared : $0
          }
      }
    }
    return ending
  }

  /// The judge's word on `claim`, asked
  /// again if it can't be used; with none,
  /// the Keeper's reading stands. Fails if
  /// no answer came.
  private func finished(
    _ claim: Claim,
    _ pending: inout Pending
  ) async throws -> Bool {
    let began = now()
    defer {
      pending.waited.judge(since(began))
    }
    for _ in 0..<Self.readings {
      do {
        return try await reviewer
          .finishing(claim)
      } catch let refused as Refused {
        pending.refused.append(refused.note)
      }
    }
    return false
  }
}

private extension Pending {
  /// Notes that `target` has no defense.
  mutating func open(_ target: Target) {
    let key = target.who.lowercased()
    wards.removeAll {
      $0.who.lowercased() == key
    }
    wards.append(
      Ward(
        who: target.who,
        defense: Defense(
          layer: target.layers.plain.layer,
          answer: .through
        )
      )
    )
  }
}
