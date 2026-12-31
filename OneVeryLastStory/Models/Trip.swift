/// The narrator taking the character to
/// another place: by one of the exits here,
/// back to one they know, or to somewhere
/// nobody has made yet.
struct Trip: Equatable, Sendable {
  let action: String
  let goal: String
}

/// What the Keeper is asked when the story
/// needs a place (since 0.14.0): the story
/// as saved, never what the player is doing
/// now.
struct Site: Sendable {
  enum Need: Equatable, Sendable {
    /// The place the character is in, whole.
    case here
    /// What's hidden in a place that was
    /// only laid out.
    case filling(Place)
    /// What lies behind each of these exits
    /// of the place at hand, laid out.
    case beyond([Exit])
    /// Somewhere the character goes that no
    /// exit here leads to, laid out.
    case toward(String)
  }

  let save: Save
  let need: Need

  /// The unseen places it may reuse.
  var spare: [Place] {
    switch need {
    case .here, .filling:
      []
    case .beyond, .toward:
      save.world.backrooms(after: save.words)
    }
  }
}

/// A place as the Keeper gives it: which
/// exit it's behind, and which unseen place
/// it was, if it reuses one.
struct Made: Equatable, Sendable {
  var place: Place
  var sign: String?
  var instead: String?
}

extension Save {
  /// Everything the player has read, to see
  /// what they've been told of.
  var words: String {
    let known = journal.flatMap {
      [$0.name, $0.note]
    }
    return (intro + log.flatMap(\.text)
      + log.compactMap(\.gist) + known)
      .joined(separator: "\n")
  }
}

extension Site {
  /// What `made` changes, or why it can't
  /// be used: something asked for is
  /// missing.
  func settings(
    from made: [Made]
  ) throws -> [Setting] {
    if case .beyond(let exits) = need {
      return try exits.map {
        try behind($0, of: made)
      }
    }
    guard let first = made.first else {
      throw Refused(site: "none given")
    }
    switch need {
    case .here:
      var place = first.place
      place.isFilled = true
      // The story has said who's here.
      place.folk = []
      return [
        .laid(place), .settled(place.name),
      ]
    case .filling(var place):
      place.isFilled = true
      place.spots = first.place.spots
      return [.laid(place)]
    case .beyond, .toward:
      return [
        .laid(
          try reusing(first),
          instead: first.instead
        ),
      ]
    }
  }

  /// The place `made` has behind `exit`.
  private func behind(
    _ exit: Exit,
    of made: [Made]
  ) throws -> Setting {
    let found = made.first {
      $0.sign?.folded == exit.sign.folded
    }
    guard let found else {
      throw Refused(
        site: "nothing behind \(exit.sign)"
      )
    }
    return .laid(
      try reusing(found),
      behind: door(exit),
      instead: found.instead
    )
  }

  private func door(_ exit: Exit) -> Door? {
    save.world.here.map {
      Door(origin: $0.name, sign: exit.sign)
    }
  }

  /// The place in `made`, with what the
  /// unseen one it reuses has, unless it
  /// says otherwise.
  private func reusing(
    _ made: Made
  ) throws -> Place {
    guard made.place.key != save.world.spot
    else {
      throw Refused(
        site: "the place they're in again"
      )
    }
    var place = made.place
    let old = spare.first {
      $0.key == made.instead?.folded
    }
    guard let old else {
      return place
    }
    if place.spots.isEmpty {
      place.spots = old.spots
      place.isFilled = old.isFilled
    }
    if place.folk.isEmpty {
      place.folk = old.folk
    }
    if place.exits.isEmpty {
      place.exits = old.exits
    }
    return place
  }

  /// What a turn goes on with when no
  /// answer could be used: a place with
  /// nothing of note.
  var plain: [Setting] {
    switch need {
    case .here:
      let name = save.world.lead
        ?? String(localized: "Here")
      return [
        .laid(bare(name)), .settled(name),
      ]
    case .filling(var place):
      place.isFilled = true
      place.spots = []
      return [.laid(place)]
    case .beyond(let exits):
      return exits.map {
        .laid(
          bare($0.sign), behind: door($0)
        )
      }
    case .toward(let name):
      return [.laid(bare(name))]
    }
  }

  private func bare(
    _ name: String
  ) -> Place {
    Place(name: name, isFilled: true)
  }
}

extension Refused {
  /// The Keeper's answer about a place, and
  /// why it can't be used.
  init(site why: String) {
    self.init(
      note: "the Keeper's place: \(why)",
      cause: ReviewError.noCall
    )
  }
}
