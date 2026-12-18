import SwiftData
import SwiftUI

/// One adventure: the story so far, then the
/// player's turn, typed or picked from the
/// suggestions (as many as Settings asks
/// for): a tap plays one, and touching and
/// holding one offers to edit it first.
/// Signed out of ChatGPT, it asks the
/// player to sign in instead.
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
    _problem = State(initialValue: problem)
    _busy = State(initialValue: playing)
    self.defaults = defaults
  }

  var body: some View {
    Group {
      if let save = campaign.save {
        playing(save)
      } else {
        unreadable
      }
    }
    .navigationTitle(campaign.title)
  }

  private func playing(
    _ save: Save
  ) -> some View {
    List {
      Section {
        ForEach(
          save.story(writing: telling.words)
        ) { line($0) }
      } header: {
        Text("Story")
      } footer: {
        Text(save.footer)
      }
      if save.pending == nil, !save.isOver,
        canPlay {
        ideas(save)
      }
    }
    .defaultScrollAnchor(.bottom)
    .safeAreaInset(edge: .bottom) {
      bar(save)
    }
    .toolbar { toolbar(save) }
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
  /// the last try stopped, then the text
  /// box, the reviewer's question, what to
  /// do with an unfinished turn, that it's
  /// being played, or (signed out) a
  /// request to sign in.
  private func bar(
    _ save: Save
  ) -> some View {
    VStack(spacing: 0) {
      if let problem {
        TurnNotice(problem: problem)
      }
      if busy, save.pending != nil {
        writing
      } else if let pending = save.pending,
        pending.question == nil {
        unfinished(pending)
      } else if save.pending != nil
        || !save.isOver {
        if !canPlay {
          signedOut
        } else if let question = save
          .pending?.question {
          asking(question, save)
        } else {
          input("Type your turn", save)
        }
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

  private func unfinished(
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

  /// A save this version can't read: kept
  /// as it is, with nothing to tap.
  private var unreadable: some View {
    List {
      Label(
        "Can’t open this adventure",
        systemImage:
          "exclamationmark.triangle"
      )
      .foregroundStyle(.red)
      Text("""
        It may be from a newer version of \
        the app, or damaged. It’s kept as \
        it was, so update the app and try \
        again.
        """)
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
        DiceView(save: save)
      } label: {
        Label("Dice", systemImage: "dice")
      }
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

  /// Signed out: ChatGPT plays every turn,
  /// so the player signs in first.
  var signedOut: some View {
    Text("""
      Sign in with ChatGPT under Settings \
      to play. ChatGPT plays each turn on \
      your plan.
      """)
      .wrapsText()
      .padding()
      .fullWidth()
      .background(.bar)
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
  /// with the picked model.
  var runner: TurnRunner {
    TurnRunner(
      narrator: Narrators.make(
        access: chatGPT, defaults: defaults
      ),
      reviewer: SampleReviewer(),
      store: context,
      telling: telling
    )
  }
}
