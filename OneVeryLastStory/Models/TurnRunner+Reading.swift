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
  /// (`readings`), and keeps what anyone
  /// hides out of it.
  private func reviewed(
    _ asked: ReviewRequest
  ) async -> Reading {
    var reading = Reading()
    while reading.notes.count
      < Self.readings {
      do {
        let review = try await reviewer
          .review(asked)
        if let why = asked.problem(
          with: review
        ) {
          reading.notes.append(why)
          // Read twice, it's good for the
          // rest: they're met plainly.
          guard reading.notes.count
            >= Self.readings
          else { continue }
        }
        reading.review = asked
          .discreet(review)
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

  /// Asks for the review of `asked`, and
  /// beside it, if the character may be
  /// hurt (`peril`), for the Guardian's
  /// answer: `pending` with the waits, that
  /// answer, and a note of each answer that
  /// couldn't be used, and the review
  /// (`nil` if none could be used). If one
  /// of them gave no answer at all, saves
  /// what the turn learned, if anything,
  /// and fails with why.
  func consult(
    _ asked: ReviewRequest,
    _ peril: Peril?,
    of pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> (
    turn: Pending, review: Review?
  ) {
    let began = now()
    async let shield = shielded(peril)
    let reading = await reviewed(asked)
    let shelter = await shield
    var turn = pending
    turn.waited.reviewing += since(began)
    turn.refused += reading.notes
    turn.add(shelter)
    let failure = reading.failure
      ?? shelter.failure
    let fresh = campaign.save == save
    if let failure {
      let learned = !reading.notes.isEmpty
        || !shelter.notes.isEmpty
        || shelter.guarding != nil
      if fresh, learned {
        var noted = save
        noted.pending = turn
        try keep(noted, in: campaign)
      }
      throw failure
    }
    guard fresh else {
      throw TurnError.stale
    }
    return (turn, reading.review)
  }
}
