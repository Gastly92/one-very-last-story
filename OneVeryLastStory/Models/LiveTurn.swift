import Foundation
import Observation

/// Work that goes on for a while, held open
/// if the app leaves the screen: gives what
/// to call once it's done.
typealias Lease = @MainActor ()
  -> @MainActor () -> Void

/// Waits until the phone is online.
typealias Online = @Sendable () async -> Void

/// One story's turn as it's played (since
/// 0.18.1). It belongs to the app (`Desk`),
/// not to a screen: it goes on while the
/// player looks elsewhere, and every screen
/// sees the same one.
///
/// A turn whose connection was lost, or that
/// went silent, is tried again by itself:
/// it resumes from its last saved step. If
/// the app is away, once it's back.
@MainActor
@Observable
final class LiveTurn {
  /// How often a turn is tried again.
  static let retries = 2

  /// What a turn waits for.
  enum Step: String {
    case readying, writing, checking
    case retrying
  }

  let campaign: Campaign
  /// The story, as it's written.
  let telling = Telling()
  /// The Keeper's work between turns.
  private let stage = Backstage()
  private let desk: Desk.Ways
  /// Whether a turn is being played.
  private(set) var isBusy: Bool
  /// What the last try stopped on.
  private(set) var problem: TurnProblem?
  /// How often this turn was tried again,
  /// and whether it's waiting to be.
  private(set) var tries = 0
  private(set) var isRetrying = false
  /// When the turn began, and when anything
  /// last came of it.
  private(set) var began: Date?
  private(set) var heard: Date?
  /// The turn being played, for tests to
  /// wait for.
  private(set) var work: Task<Void, Never>?
  /// Which of its cards are new.
  let cards = FreshCards()
  /// What's in the turn box, kept until
  /// it's sent.
  var draft: String {
    didSet {
      if !campaign.isGone {
        desk.drafts.keep(
          draft, for: campaign
        )
      }
    }
  }

  init(
    _ campaign: Campaign,
    with desk: Desk.Ways,
    isBusy: Bool = false,
    problem: TurnProblem? = nil
  ) {
    self.campaign = campaign
    self.desk = desk
    self.isBusy = isBusy
    self.problem = problem
    draft = desk.drafts.draft(for: campaign)
  }

  /// What the turn is waiting for now.
  var step: Step {
    guard !isRetrying else {
      return .retrying
    }
    guard !campaign.isGone,
      let pending = campaign.save?.pending
    else { return .readying }
    return pending.draft == nil
      ? .writing : .checking
  }

  /// The same, for the screen.
  var note: String {
    switch step {
    case .readying:
      String(localized: "Getting ready…")
    case .writing:
      String(
        localized: "The narrator is writing…"
      )
    case .checking:
      String(localized: "Checking the turn…")
    case .retrying:
      String(localized: """
        The connection was lost. Trying \
        again…
        """)
    }
  }

  /// How the turn stands, for the report;
  /// nothing if none is being played.
  var facts: [String: String] {
    guard isBusy else {
      return [:]
    }
    return [
      "step": step.rawValue,
      "tries": "\(tries)",
      "began": began?.ISO8601Format() ?? "",
      "heard": heard?.ISO8601Format() ?? "",
    ]
  }

  /// Plays a turn's `work`, unless one is
  /// being played.
  func run(
    _ job: @escaping @MainActor () async
      throws -> Void,
    with runner: TurnRunner
  ) {
    guard !isBusy else {
      return
    }
    isBusy = true
    cards.begin(campaign.save)
    problem = nil
    tries = 0
    began = Date()
    heard = began
    work = Task {
      problem = await finish(
        job, with: runner
      )
      isBusy = false
    }
  }

  /// Sends what's in the box: a turn, or the
  /// answer to the reviewer's question. It's
  /// back in the box if it wasn't taken.
  func send(with runner: TurnRunner) {
    let text = draft
    run(
      { [self] in
        let before = stored
        draft = ""
        do {
          try await runner.submit(
            text, in: campaign
          )
        } catch {
          if !campaign.isGone,
            stored == before {
            draft = text
          }
          throw error
        }
      },
      with: runner
    )
  }

  /// Finishes the unfinished turn.
  func resume(with runner: TurnRunner) {
    run(
      { [campaign] in
        runner.halt(campaign, false)
        try await runner.resume(campaign)
      },
      with: runner
    )
  }

  /// Finishes a turn that was cut off as the
  /// app closed.
  func reopen(with runner: TurnRunner) {
    guard !isBusy,
      campaign.save?.isCutOff == true
    else { return }
    runner.note(
      .failed(Mishap.cut), in: campaign
    )
    resume(with: runner)
  }

  /// Drops the unfinished turn. What the
  /// player wrote goes back in the box,
  /// unless there's something in it.
  func discard(with runner: TurnRunner) {
    let text = campaign.save?.pending?
      .message
    do {
      try runner.discard(campaign)
      problem = nil
      if draft.isEmpty {
        draft = text ?? ""
      }
    } catch {
      problem = TurnProblem(error)
    }
  }

  /// Plays `job`, and the rest of its turn
  /// again while only the connection fails.
  private func finish(
    _ job: @escaping @MainActor () async
      throws -> Void,
    with runner: TurnRunner
  ) async -> TurnProblem? {
    var stop = await attempt(
      job, with: runner
    )
    while stop?.isLost == true,
      tries < Self.retries,
      canResume {
      isRetrying = true
      await desk.presence.back()
      await reconnect()
      await desk.presence.back()
      tries += 1
      heard = Date()
      isRetrying = false
      stop = await attempt(
        { [campaign] in
          try await runner.resume(campaign)
        },
        with: runner
      )
    }
    if stop != nil {
      runner.halt(campaign, true)
    }
    return stop
  }

  /// Waits a moment, then until the phone is
  /// online, as long as a silent turn is
  /// waited for.
  private func reconnect() async {
    let patience = desk.patience
    try? await Task.sleep(
      for: patience.tick
    )
    guard let online = desk.online else {
      return
    }
    let waiting = Task { await online() }
    let clock = Task {
      try? await Task.sleep(
        for: patience.tick * patience.ticks
      )
      waiting.cancel()
    }
    await waiting.value
    clock.cancel()
  }

  /// Whether there's a turn to go on with.
  private var canResume: Bool {
    guard !campaign.isGone,
      let pending = campaign.save?.pending
    else { return false }
    return pending.question == nil
  }

  /// Plays `job` once, given up on when
  /// nothing comes of it for too long.
  private func attempt(
    _ job: @escaping @MainActor () async
      throws -> Void,
    with runner: TurnRunner
  ) async -> TurnProblem? {
    let release = desk.hold?()
    defer { release?() }
    let playing = Task {
      await stage.run(
        job, with: runner, in: campaign
      )
    }
    let watching = Task {
      await watch(playing)
    }
    defer { watching.cancel() }
    return await playing.value
  }

  /// Stops `playing` once nothing was heard
  /// for `Patience.ticks` in a row.
  private func watch(
    _ playing: Task<TurnProblem?, Never>
  ) async {
    var last = trace
    var quiet = 0
    while quiet < desk.patience.ticks {
      try? await Task.sleep(
        for: desk.patience.tick
      )
      guard !Task.isCancelled else {
        return
      }
      let next = trace
      quiet = next == last ? quiet + 1 : 0
      if quiet == 0 {
        heard = Date()
      }
      last = next
    }
    playing.cancel()
  }

  /// What changes as a turn goes on: its
  /// words, and its save.
  private var trace: [Data] {
    [Data(telling.words.utf8), stored]
  }

  /// The story as it's saved.
  private var stored: Data {
    campaign.isGone ? Data() : campaign.data
  }
}
