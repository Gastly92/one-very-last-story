import SwiftData
import SwiftUI

/// One adventure: the story so far, then the
/// player's turn, typed or picked from the
/// suggestions (as many as Settings asks
/// for): a tap plays one, and touching and
/// holding one offers to edit it first.
/// Signed out of ChatGPT, it asks the
/// player to sign in instead; signed in,
/// it says once, before the first turn,
/// that ChatGPT plays on their plan.
/// The story is written out as it's told,
/// and each roll shows once it's saved.
/// Each step of a turn is saved as it
/// happens; an unfinished turn can be
/// finished, or dropped if nothing was
/// rolled. The reviewer's question waits
/// for the player's answer. A save that
/// can't be read shows an error and is left
/// alone.
struct CampaignView: View {
  @Environment(\.modelContext)
  private var context
  @Environment(\.chatGPT)
  private var chatGPT
  @AppStorage private var count: Int
  /// Whether the plan notice was read (see
  /// `Narrators.needsNotice`).
  @AppStorage private var told: Bool
  @State private var draft = ""
  @State private var busy: Bool
  @State private var problem: TurnProblem?
  @State private var telling = Telling()

  let campaign: Campaign
  /// Where the picked model is kept (see
  /// `Narrators`).
  private let defaults: UserDefaults

  /// `playing`: a turn is being played (for
  /// screenshots of one).
  init(
    campaign: Campaign,
    defaults: UserDefaults,
    problem: TurnProblem? = nil,
    playing: Bool = false
  ) {
    self.campaign = campaign
    _count = AppStorage(
      wrappedValue: Suggestions.standard,
      Suggestions.key,
      store: defaults
    )
    _told = AppStorage(
      wrappedValue: false,
      Narrators.noticeKey,
      store: defaults
    )
    _problem = State(initialValue: problem)
    _busy = State(initialValue: playing)
    self.defaults = defaults
  }

  var body: some View {
    Group {
      if let save = campaign.save {
        playing(save)
      } else {
        Unreadable()
      }
    }
    .navigationTitle(campaign.title)
  }

  private func playing(
    _ save: Save
  ) -> some View {
    let lines = save.story(
      writing: telling.words
    )
    return ScrollViewReader { proxy in
      story(save, lines)
        .safeAreaInset(edge: .bottom) {
          VStack(spacing: 0) {
            StoryJumps(lines: lines) {
              proxy.scrollTo($0, anchor: $1)
            }
            bar(save)
          }
        }
    }
    .toolbar { toolbar(save) }
  }

  private func story(
    _ save: Save,
    _ lines: [Line]
  ) -> some View {
    List {
      Section {
        ForEach(lines) { line($0) }
      } header: {
        Text("Story")
      } footer: {
        if let footer = save.footer {
          Text(footer)
        }
      }
      if save.pending == nil, !save.isOver,
        canPlay, !needsNotice {
        ideas(save)
      }
    }
    .defaultScrollAnchor(.bottom)
  }

  private func line(
    _ line: Line
  ) -> some View {
    let kind = line.kind
    let small = kind == .detail
    return Text(line.text)
      .font(small ? .footnote : .body)
      .italic(kind == .player)
      .foregroundStyle(
        kind == .narration
          ? .primary : .secondary
      )
  }

  /// The suggestions: a tap plays one;
  /// touch and hold to edit it first.
  private func ideas(
    _ save: Save
  ) -> some View {
    Section("What do you do?") {
      ForEach(
        Suggestions.shown(
          save.suggestions, count: count
        ),
        id: \.self
      ) { idea in
        Button(idea) { pick(idea) }
          .contextMenu {
            Button(
              "Edit", systemImage: "pencil"
            ) {
              draft = idea
            }
          }
      }
    }
    .disabled(busy)
  }

  /// Pinned under the story: a problem, if
  /// the last try stopped, then that a turn
  /// is being played, or the player's next
  /// step (`next`).
  private func bar(
    _ save: Save
  ) -> some View {
    VStack(spacing: 0) {
      if let problem {
        TurnNotice(problem: problem)
      }
      if busy, save.pending != nil {
        writing
      } else if save.pending != nil
        || !save.isOver {
        next(save)
      }
    }
  }

  private func input(
    _ prompt: LocalizedStringKey,
    _ save: Save
  ) -> some View {
    TurnBox(
      prompt: prompt,
      text: $draft,
      canSend: save.canSend(draft),
      send: send
    )
    .disabled(busy)
  }

  /// The reviewer's question, and the box
  /// for the answer.
  private func asking(
    _ question: String,
    _ save: Save
  ) -> some View {
    VStack(spacing: 0) {
      Text(question)
        .wrapsText()
        .padding([.horizontal, .top])
        .fullWidth(.leading)
        .background(.bar)
      input("Your answer", save)
    }
  }

  @ToolbarContentBuilder
  private func toolbar(
    _ save: Save
  ) -> some ToolbarContent {
    ToolbarItemGroup(
      placement: .primaryAction
    ) {
      NavigationLink {
        CharacterView(save: save)
      } label: {
        Label(
          "Character",
          systemImage: "person"
        )
      }
      NavigationLink {
        SkillsView(save: save)
      } label: {
        Label(
          "Skills", systemImage: "sparkles"
        )
      }
      NavigationLink {
        JournalView(save: save, in: campaign)
      } label: {
        Label(
          "Journal", systemImage: "book"
        )
      }
      styleLink(save)
    }
  }

  /// Opens how the story is told.
  private func styleLink(
    _ save: Save
  ) -> some View {
    NavigationLink {
      StyleView(save: save) {
        campaign.restyle($0)
      }
    } label: {
      Label(
        "How it’s told",
        systemImage: "slider.horizontal.3"
      )
    }
  }

  /// Sends the box: a turn, or the answer
  /// to the reviewer's question.
  private func send() {
    let text = draft
    run {
      try await runner.submit(
        text, in: campaign
      )
      draft = ""
    }
  }

  /// Plays a suggestion as it is.
  private func pick(_ idea: String) {
    run {
      try await runner.submit(
        idea, in: campaign
      )
    }
  }

  private func resume() {
    run { try await runner.resume(campaign) }
  }

  private func discard() {
    run { try runner.discard(campaign) }
  }

  /// Runs a turn's work, showing a problem
  /// if it fails.
  private func run(
    _ work: @escaping @MainActor ()
      async throws -> Void
  ) {
    busy = true
    Task {
      problem = await TurnRunner.run(work)
      busy = false
    }
  }
}

private extension CampaignView {
  /// While a turn plays, written out above.
  var writing: some View {
    Text("The narrator is writing…")
      .foregroundStyle(.secondary)
      .wrapsText()
      .padding()
      .fullWidth()
      .background(.bar)
  }

  /// The player's next step: signing in,
  /// reading the plan notice, finishing an
  /// unfinished turn, answering the
  /// reviewer's question, or a new turn.
  @ViewBuilder
  func next(_ save: Save) -> some View {
    if !canPlay {
      SignInNotice(
        pending: save.pending,
        discard: discard
      )
      .disabled(busy)
    } else if needsNotice {
      PlanNotice {
        Narrators.agree(defaults)
        told = true
      }
    } else if let pending = save.pending,
      pending.question == nil {
      unfinished(pending)
    } else if let question = save.pending?
      .question {
      asking(question, save)
    } else {
      input("Type your turn", save)
    }
  }

  func unfinished(
    _ pending: Pending
  ) -> some View {
    VStack(spacing: 12) {
      Text("""
        Your last turn didn’t finish. \
        Finish it to carry on.
        """)
        .wrapsText()
      HStack {
        Button("Finish turn", action: resume)
          .buttonStyle(.borderedProminent)
        if pending.rolls.isEmpty {
          Button(
            "Discard turn",
            role: .destructive,
            action: discard
          )
          .buttonStyle(.bordered)
        }
      }
    }
    .padding()
    .fullWidth()
    .background(.bar)
    .disabled(busy)
  }

  /// Whether to show the plan notice (see
  /// `Narrators`); reads `told` so the
  /// screen redraws once it's read.
  var needsNotice: Bool {
    !told && Narrators.needsNotice(
      access: chatGPT,
      defaults: defaults
    )
  }

  /// Whether turns can be played (see
  /// `Narrators`).
  var canPlay: Bool {
    Narrators.canPlay(
      access: chatGPT,
      defaults: defaults
    )
  }

  /// Plays the campaign's turns, on ChatGPT
  /// with the picked model, which reviews
  /// them too.
  var runner: TurnRunner {
    TurnRunner(
      narrator: Narrators.make(
        access: chatGPT, defaults: defaults
      ),
      reviewer: Narrators.reviewer(
        access: chatGPT, defaults: defaults
      ),
      store: context,
      telling: telling
    )
  }
}
