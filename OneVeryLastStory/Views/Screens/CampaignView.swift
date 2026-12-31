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
  @Environment(\.defaultMinListRowHeight)
  private var minRow
  @AppStorage private var count: Int
  /// Whether the plan notice was read (see
  /// `Narrators.needsNotice`).
  @AppStorage private var told: Bool
  @State private var draft = ""
  @State private var busy: Bool
  @State private var problem: TurnProblem?
  @State private var telling = Telling()
  /// The Keeper's work between turns.
  @State private var stage = Backstage()
  /// The screen open from the toolbar.
  @State private var page: ToolbarPage?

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
    let ideas = shown(save)
    return ScrollViewReader { proxy in
      story(save, lines, ideas)
        .safeAreaInset(edge: .bottom) {
          VStack(spacing: 0) {
            StoryJumps(lines: lines) {
              proxy.show($0)
            }
            bar(save)
          }
        }
    }
    .toolbar { toolbar }
    .navigationDestination(item: $page) {
      ToolbarPageView(
        page: $0, save: save, in: campaign
      )
    }
  }

  private func story(
    _ save: Save,
    _ lines: [Line],
    _ ideas: [String]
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
      if !ideas.isEmpty {
        picks(ideas)
      }
      StoryEnd()
    }
    .thinRows()
    .defaultScrollAnchor(.bottom)
    // Dragging the story puts the
    // keyboard away.
    .scrollDismissesKeyboard(.immediately)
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
      .frame(minHeight: rowHeight)
  }

  /// The suggestions: a tap plays one;
  /// touch and hold to edit it first.
  private func picks(
    _ ideas: [String]
  ) -> some View {
    Section("What do you do?") {
      ForEach(ideas, id: \.self) { idea in
        Button(idea) { pick(idea) }
          .contextMenu {
            Button(
              "Edit", systemImage: "pencil"
            ) {
              draft = idea
            }
          }
          .frame(minHeight: rowHeight)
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

  /// The character, skills, journal and
  /// how the story is told. Each puts the
  /// keyboard away first (`open`).
  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItemGroup(
      placement: .primaryAction
    ) {
      Button(
        "Character", systemImage: "person"
      ) {
        open(.character)
      }
      Button(
        "Skills", systemImage: "sparkles"
      ) {
        open(.skills)
      }
      Button(
        "Journal", systemImage: "book"
      ) {
        open(.journal)
      }
      Button(
        "How it’s told",
        systemImage: "slider.horizontal.3"
      ) {
        open(.style)
      }
    }
  }

  /// Opens a toolbar screen with the
  /// keyboard put away: left up, it came
  /// back on the way back and covered the
  /// turn box, with no way to close it.
  private func open(_ next: ToolbarPage) {
    Keyboard.dismiss()
    page = next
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
      problem = await stage.run(
        work, with: runner, in: campaign
      )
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
      UnfinishedTurn(
        canDiscard: pending.canDrop,
        resume: resume,
        discard: discard
      )
      .disabled(busy)
    } else if let question = save.pending?
      .question {
      asking(question, save)
    } else {
      input("Type your turn", save)
    }
  }

  /// The suggestions to show, as many as
  /// Settings asks for: none while a turn
  /// is unfinished, the story is over or
  /// turns can't be played yet.
  func shown(_ save: Save) -> [String] {
    guard save.pending == nil, !save.isOver,
      canPlay, !needsNotice
    else { return [] }
    return Suggestions.shown(
      save.suggestions, count: count
    )
  }

  /// A row's least height (`thinRows`).
  var rowHeight: CGFloat { minRow - 30 }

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
