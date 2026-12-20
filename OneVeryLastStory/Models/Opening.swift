import Foundation

/// How a new adventure opens, written from
/// the player's idea: its title, the
/// story's first words, the character's
/// full health, what they carry (each item
/// with a place, if it isn't in the pack)
/// and what the player might do first.
/// Also what the character can do, if the
/// writer gave any: pools, each starting
/// full, and skills.
struct Opening: Decodable, Equatable,
  Sendable {
  /// A pool as `begin` writes it: its
  /// name and how much it holds.
  struct Reserve: Decodable, Equatable,
    Sendable {
    let name: String
    let size: Int
  }

  let title: String
  let intro: [String]
  let health: Int
  var items: [Stack]
  let suggestions: [String]
  var pools: [Reserve]?
  var skills: [ToolTrait]?
  /// How much the character can carry by
  /// themselves, if the writer said.
  var carry: Double?

  /// The opening's save. Pools and skills
  /// go through the ledger one by one, so
  /// one it refuses (a blank name, one too
  /// many, a skill drawing on a pool
  /// that isn't there) is left out and
  /// the rest stay. A pool named twice
  /// is the first.
  var save: Save {
    var begun = Save(
      health: health,
      maxHealth: health,
      items: items.map(\.tidy),
      intro: intro,
      log: [],
      scene: 0,
      suggestions: suggestions,
      revision: 0
    )
    begun.limit = carry
      .flatMap(Detail.sized)
    for pool in pools ?? []
    where !begun.hasPool(pool.name) {
      begun.award(
        .grow(
          pool: pool.name, amount: pool.size
        )
      )
    }
    for skill in skills ?? [] {
      begun.award(.learn(skill.trait))
    }
    return begun
  }

  /// A new adventure that opens this way,
  /// started at `date`.
  @MainActor
  func campaign(at date: Date) -> Campaign {
    let campaign = Campaign(
      title: title, created: date
    )
    campaign.keep(save)
    return campaign
  }

  /// Has `writer` open an adventure from
  /// `pitch` (its own idea, if blank), and
  /// gives it to `begin`, started at
  /// `date`; what to show if it
  /// couldn't (`nil`: it began).
  @MainActor
  static func write(
    _ pitch: String,
    with writer: any Writer,
    at date: Date,
    begin: (Campaign) -> Void
  ) async -> PitchProblem? {
    do {
      let opening = try await writer.open(
        pitch.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
      )
      begin(opening.campaign(at: date))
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
  /// Applies `power` if the ledger takes
  /// it.
  mutating func award(_ power: Power) {
    self = (try? applying(
      [.power(power)]
    )) ?? self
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
  func open(_ pitch: String) -> Opening {
    let start = Save.start()
    return Opening(
      title: pitch.isEmpty
        ? Sample.title : pitch,
      intro: start.intro,
      health: start.health,
      items: start.items,
      suggestions: start.suggestions
    )
  }
}

/// What the new-adventure screen says when
/// an opening couldn't be written.
enum PitchProblem: Equatable {
  /// Something failed: try again.
  case failed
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
      self = .failed
    }
  }

  /// What the screen shows.
  var message: String {
    switch self {
    case .failed:
      String(localized: """
        ChatGPT couldn’t write that \
        adventure. Try again.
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
