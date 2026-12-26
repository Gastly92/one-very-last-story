extension TurnRunner {
  /// How many times a turn asks for its
  /// review before going on without one.
  static let readings = 2

  /// What asking for a review gave: the
  /// review, if any answer could be used,
  /// a note of each that couldn't, and
  /// the failure if no answer came
  /// (offline, usage).
  private struct Reading {
    var review: Review?
    var notes: [String] = []
    var failure: (any Error)?
  }

  /// Asks for the review of `asked`, again
  /// while its answer can't be used
  /// (`readings`).
  private func reviewed(
    _ asked: ReviewRequest
  ) async -> Reading {
    var reading = Reading()
    while reading.notes.count
      < Self.readings {
      do {
        reading.review = try await reviewer
          .review(asked)
        return reading
      } catch let refused as Refused {
        reading.notes.append(refused.note)
      } catch {
        reading.failure = error
        return reading
      }
    }
    return reading
  }

  /// Asks for the review of `draft`
  /// (`asked`): `pending` with the wait
  /// and a note of each answer that
  /// couldn't be used, and the review. If
  /// none could be used, commits the turn
  /// as the narrator told it and gives no
  /// review. If no answer came, saves the
  /// notes, if any, and fails with why.
  func consult(
    _ asked: ReviewRequest,
    on draft: Ending,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> (
    turn: Pending, review: Review?
  ) {
    let began = now()
    let reading = await reviewed(asked)
    var turn = pending
    turn.waited.reviewing += since(began)
    turn.refused += reading.notes
    let fresh = campaign.save == save
    if let failure = reading.failure {
      if fresh, !reading.notes.isEmpty {
        var noted = save
        noted.pending = turn
        try keep(noted, in: campaign)
      }
      throw failure
    }
    guard fresh else {
      throw TurnError.stale
    }
    if reading.review == nil {
      try commit(
        draft,
        of: turn,
        save,
        in: campaign,
        as: turn.unreadable
      )
    }
    return (turn, reading.review)
  }
}
