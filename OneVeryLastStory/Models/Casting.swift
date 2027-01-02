/// What the Keeper is asked when someone in
/// the story needs a sheet (since 0.11.0):
/// the story as saved and who they are,
/// never what the player is doing now, so
/// it can't be kind or cruel about it.
struct Casting: Sendable {
  let save: Save
  /// Those whose sheets to make.
  let people: [Companion]
}

extension Casting {
  /// Everyone here, or with the character,
  /// whose sheet isn't made, on `sheet`.
  init(_ save: Save, on sheet: Save) {
    self.init(
      save: save, people: sheet.unmade
    )
  }

  /// Why `made` can't be used, if it can't:
  /// someone is missing.
  func problem(
    with made: [Companion]
  ) -> String? {
    lacking(made).first.map {
      "no sheet for \($0.name)"
    }
  }

  /// Those `made` has no sheet for.
  private func lacking(
    _ made: [Companion]
  ) -> [Companion] {
    let names = made.filter(\.isMade)
      .map(\.key)
    return people.filter {
      !names.contains($0.key)
    }
  }

  /// `made`, for those asked about alone,
  /// with a plain sheet for whoever it
  /// lacks.
  func filled(
    _ made: [Companion]
  ) -> [Companion] {
    let asked = people.map(\.key)
    return made.filter {
      $0.isMade && asked.contains($0.key)
    } + lacking(made).map(\.plain)
  }

  /// Everyone with a plain sheet: the
  /// scripted sample's.
  var plain: [Companion] {
    people.map(\.plain)
  }
}

extension Companion {
  /// What one ordinary person can take.
  private static let grit = 6

  /// A plain sheet, when the Keeper gave
  /// none: only their own grit, more for a
  /// crowd.
  var plain: Self {
    var made = self
    let size = Self.grit * min(count, 10)
    made.layers = [
      Layer(String(localized: "Grit"), size),
    ]
    return made
  }
}

extension TurnRunner {
  /// What asking for sheets gave: the
  /// sheets, and a note of each answer that
  /// couldn't be used.
  struct Drawn {
    var made: [Companion] = []
    var notes: [String] = []
  }

  /// Has the Keeper make the sheets
  /// `casting` asks for, again while its
  /// answer can't be used (`readings`);
  /// after that, whoever is missing gets a
  /// plain one. Fails if no answer came.
  func draw(
    _ casting: Casting
  ) async throws -> Drawn {
    var drawn = Drawn()
    while drawn.notes.count < Self.readings {
      do {
        let made = try await reviewer
          .making(casting)
        drawn.made = deal(
          casting.filled(made), for: casting
        )
        guard let why = casting.problem(
          with: made
        ) else { return drawn }
        drawn.notes.append(
          "the Keeper's sheets: \(why)"
        )
      } catch let refused as Refused {
        drawn.made = casting.plain
        drawn.notes.append(refused.note)
      }
    }
    return drawn
  }

  /// The turn with the sheets its harm
  /// needs, if `draft` ends on a blow for
  /// someone who has none yet; `nil` if
  /// everyone has theirs.
  func casting(
    _ pending: Pending,
    _ draft: Ending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    let sheet = try save.applying(
      pending.effects
    )
    let hurt = (draft.strikes ?? [])
      .compactMap(\.who)
      .compactMap(sheet.person)
    guard hurt.contains(where: {
      !$0.isMade
    }) else { return nil }
    let began = now()
    let drawn = try await draw(
      Casting(save, on: sheet)
    )
    guard campaign.save == save else {
      throw TurnError.stale
    }
    var turn = pending
    turn.made += drawn.made
    turn.refused += drawn.notes
    turn.waited.reviewing += since(began)
    return turn
  }

  /// Has the Keeper make the sheets still
  /// missing, between turns, while the
  /// player reads. They land only in the
  /// story as it was: not once a turn has
  /// begun, or it's gone. If no answer
  /// came, the next turn's end asks again.
  func furnish(_ campaign: Campaign) async {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil, !save.isOver,
      !save.unmade.isEmpty,
      let drawn = try? await draw(
        Casting(save, on: save)
      ),
      !campaign.isGone,
      let fresh = campaign.save,
      fresh.pending == nil,
      fresh.revision == save.revision,
      let next = try? fresh.applying(
        drawn.made.map(Effect.sheet)
      )
    else { return }
    try? keep(next, in: campaign)
  }
}

/// The Keeper's work between turns: one job
/// at a time, waited for by the next turn,
/// so what it's making isn't lost.
@MainActor
final class Backstage {
  private var work: Task<Void, Never>?
  /// The places being made. The next turn
  /// doesn't wait for them.
  private(set) var survey: Task<Void, Never>?
  /// One made while a turn was played, to
  /// put in once it's over.
  private var plan: Survey?
  /// What the Joker is up to, and what it
  /// did while a turn was played. No turn
  /// waits for it either.
  private(set) var antic: Task<Void, Never>?
  private var trick: Trick?
  /// Quests made while a turn was played.
  private var yarn: Yarn?

  /// Starts `job`, given up on after
  /// `patience`.
  func start(
    patience: Duration = .seconds(30),
    _ job: @escaping @MainActor () async
      -> Void
  ) {
    let made = Task { await job() }
    work = made
    Task {
      try? await Task.sleep(for: patience)
      made.cancel()
    }
  }

  /// Runs a turn's `work` once the last job
  /// is done, and gives what the screen
  /// should say if it stops. Then `runner`
  /// has the sheets still missing made, and
  /// the places the story may need next,
  /// while the player reads.
  func run(
    _ work: @MainActor () async throws
      -> Void,
    with runner: TurnRunner,
    in campaign: Campaign
  ) async -> TurnProblem? {
    await wait()
    let problem = await TurnRunner.run(work)
    if let problem {
      runner.note(problem, in: campaign)
    }
    start { await runner.furnish(campaign) }
    if let plan {
      runner.land(plan, in: campaign)
    }
    plan = nil
    if let trick {
      runner.land(trick, in: campaign)
    }
    trick = nil
    if let yarn {
      runner.land(yarn, in: campaign)
    }
    yarn = nil
    explore(with: runner, in: campaign)
    play(with: runner, in: campaign)
    return problem
  }

  private func explore(
    with runner: TurnRunner,
    in campaign: Campaign
  ) {
    if survey == nil {
      survey = Task {
        plan = await runner.survey(campaign)
        survey = nil
      }
    }
  }

  /// Has the Keeper make quests once the
  /// places are made, if it's time; then has
  /// the Joker stir, and the Keeper make
  /// what it opened.
  private func play(
    with runner: TurnRunner,
    in campaign: Campaign
  ) {
    guard antic == nil else {
      return
    }
    antic = Task {
      await survey?.value
      yarn = await runner.weave(campaign)
      trick = await runner.trick(campaign)
      antic = nil
      if !campaign.isGone,
        campaign.save?.mischief.stir != nil {
        explore(with: runner, in: campaign)
      }
    }
  }

  /// Returns once the job is done.
  func wait() async {
    await work?.value
  }
}
