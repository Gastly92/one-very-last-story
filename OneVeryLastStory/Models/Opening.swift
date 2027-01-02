import Foundation

/// How a new adventure opens, written from
/// the player's idea: its title, the
/// story's first words, the character's
/// layers, what they carry (each item
/// with a place, if it isn't in the pack)
/// and what the player might do first.
/// Also what the character can do, if the
/// writer gave any: pools, each starting
/// full, and skills.
struct Opening: Decodable, Equatable,
  Sendable {
  /// A pool as `begin` writes it: its
  /// name, how much it holds and how it
  /// comes back. A layer too, which has no
  /// such way.
  struct Reserve: Decodable, Equatable,
    Sendable {
    let name: String
    let size: Int
    var refill: Refill?
  }

  let title: String
  let intro: [String]
  /// What keeps the character in the
  /// fight, outermost first, each whole.
  let layers: [Reserve]
  var items: [Stack]
  let suggestions: [String]
  var pools: [Reserve]?
  var skills: [ToolTrait]?
  /// How much the character can carry by
  /// themselves, if the writer said.
  var carry: Double?
  /// What they must see to as time passes,
  /// and the time of day the story starts
  /// at, in minutes since midnight.
  var needs: [Want]?
  var time: Int?
  /// What the app drew for a surprise; the
  /// writer doesn't send it.
  var spark: Spark?

  /// The opening's save. Needs, pools and
  /// skills go through the ledger one by
  /// one, so one it refuses (a blank name,
  /// one too many, a skill drawing on a
  /// pool that isn't there) is left out
  /// and the rest stay. A pool named twice
  /// is the first.
  var save: Save {
    var begun = Save(
      layers: layers.map {
        Layer(
          $0.name.cut(to: Layer.nameLength),
          $0.size
        )
      },
      items: items.map(\.tidy),
      intro: intro,
      log: [],
      scene: 0,
      suggestions: suggestions,
      revision: 0
    )
    if let carry {
      begun.cap(carry)
    }
    if let time {
      begun.upkeep.clock = time.held(
        to: 0...Upkeep.day - 1
      )
    }
    for need in needs ?? []
    where begun.needs
      .slot(of: need.name) == nil {
      begun.award(.need(need))
    }
    for pool in pools ?? []
    where !begun.hasPool(pool.name) {
      begun.award(
        .power(
          .grow(
            pool: pool.name,
            amount: pool.size,
            refill: pool.refill
          )
        )
      )
    }
    for skill in skills ?? [] {
      begun.award(
        .power(.learn(skill.trait))
      )
    }
    return begun
  }

  /// A new adventure that opens this way,
  /// started at `date` and told in
  /// `style`, written from `idea` (`nil`: a
  /// surprise).
  @MainActor
  func campaign(
    at date: Date,
    style: Style? = nil,
    from idea: String? = nil
  ) -> Campaign {
    let campaign = Campaign(
      title: title, created: date
    )
    var begun = save
    begun.style = style
    begun.pitch = Pitch(
      idea: idea, drawn: spark?.drawn ?? []
    )
    campaign.keep(begun)
    return campaign
  }

  /// Has `writer` open an adventure from
  /// `pitch` (its own idea, if blank), and
  /// gives it to `begin`, started at
  /// `date` and told in `style`; what to
  /// show if it couldn't (`nil`: it
  /// began).
  @MainActor
  static func write(
    _ pitch: String,
    with writer: any Writer,
    style: Style?,
    at date: Date,
    begin: (Campaign) -> Void
  ) async -> PitchProblem? {
    let idea = pitch.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    do {
      let opening = try await writer
        .open(idea)
      begin(
        opening.campaign(
          at: date,
          style: style,
          from: idea.isEmpty ? nil : idea
        )
      )
      return nil
    } catch {
      return PitchProblem(error)
    }
  }

  /// Where the idea being typed is kept
  /// until it begins, so it outlasts the
  /// new-adventure sheet (say, a trip to
  /// Settings to sign in).
  static let draftKey = "pitchDraft"

  /// The typed `draft` once `pitch` has
  /// begun an adventure: used up if it was
  /// the pitch, kept if the writer was
  /// asked for a surprise (an empty
  /// pitch).
  static func kept(
    _ draft: String,
    writing pitch: String
  ) -> String {
    pitch.isEmpty ? draft : ""
  }

  /// Whether `pitch` is an idea to write
  /// from.
  static func isIdea(
    _ pitch: String
  ) -> Bool {
    !pitch.trimmingCharacters(
      in: .whitespacesAndNewlines
    ).isEmpty
  }
}

private extension Save {
  /// Applies `effect` if the ledger takes
  /// it.
  mutating func award(_ effect: Effect) {
    self = (try? applying([effect])) ?? self
  }
}

/// Writes a new adventure's opening from
/// the player's idea, or from its own if
/// `pitch` is empty.
protocol Writer: Sendable {
  func open(
    _ pitch: String
  ) async throws -> Opening
}

/// The writer in UI and snapshot tests:
/// the sample's opening, titled with the
/// player's idea, or as the sample if
/// there's none.
struct SampleWriter: Writer {
  /// Told the last step, as it gets there.
  var progress: Progress?

  func open(
    _ pitch: String
  ) async -> Opening {
    await progress?(.checking)
    let start = Save.start()
    return Opening(
      title: pitch.isEmpty
        ? Sample.title : pitch,
      intro: start.intro,
      layers: start.layers.map {
        Opening.Reserve(
          name: $0.name, size: $0.full
        )
      },
      items: start.items,
      suggestions: start.suggestions
    )
  }
}

/// What the new-adventure screen says when
/// an opening couldn't be written.
enum PitchProblem: Equatable {
  /// Something failed: try again. With
  /// the error's code, to report
  /// (`Diagnosis`).
  case failed(String)
  /// ChatGPT needs a sign-in.
  case signedOut
  /// The ChatGPT plan's usage ran out.
  case usageLimit

  init(_ error: any Error) {
    switch error {
    case ChatGPTError.signedOut:
      self = .signedOut
    case ChatGPTError.usageLimit:
      self = .usageLimit
    default:
      self = .failed(Diagnosis.code(error))
    }
  }

  /// The error's code, when nothing more
  /// is known about it.
  var detail: String? {
    if case .failed(let detail) = self {
      return detail
    }
    return nil
  }

  /// What the screen shows.
  var message: String {
    switch self {
    case .failed:
      String(localized: """
        ChatGPT couldn’t write that \
        story. Try again.
        """)
    case .signedOut:
      String(localized: """
        Your ChatGPT sign-in ended. Sign in \
        again under Settings, then try \
        again.
        """)
    case .usageLimit:
      String(localized: """
        Your ChatGPT plan has no usage left \
        for this app for now. Check Usage \
        in ChatGPT’s settings, or try \
        again later.
        """)
    }
  }
}
