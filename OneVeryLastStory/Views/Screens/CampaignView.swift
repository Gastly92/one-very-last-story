import SwiftData
import SwiftUI

/// One adventure: the story so far, then the
/// player's turn, typed or picked from the
/// suggestions (as many as Settings asks
/// for). Each step of a turn is saved as it
/// happens; an unfinished turn can be
/// finished, or dropped if nothing was
/// rolled. A save that can't be read shows
/// an error and is left alone.
struct CampaignView: View {
  @Environment(\.modelContext)
  private var context
  @AppStorage private var count: Int
  @State private var draft = ""
  @State private var busy = false
  @State private var failed: Bool

  let campaign: Campaign

  init(
    campaign: Campaign,
    defaults: UserDefaults,
    failed: Bool = false
  ) {
    self.campaign = campaign
    _count = AppStorage(
      wrappedValue: Suggestions.standard,
      Suggestions.key,
      store: defaults
    )
    _failed = State(initialValue: failed)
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
        ForEach(save.story) { line($0) }
      } header: {
        Text("Story")
      } footer: {
        Text(save.footer)
      }
      if save.pending == nil, !save.isOver {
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

  /// The suggestions: a tap fills the box.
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
        Button(idea) { draft = idea }
      }
    }
    .disabled(busy)
  }

  /// Pinned under the story: a problem, if
  /// the last try failed, then the text box
  /// or what to do with an unfinished turn.
  private func bar(
    _ save: Save
  ) -> some View {
    VStack(spacing: 0) {
      if failed {
        problem
      }
      if let pending = save.pending {
        unfinished(pending)
      } else if !save.isOver {
        input(save)
      }
    }
  }

  private func input(
    _ save: Save
  ) -> some View {
    HStack {
      TextField(
        "Type your turn", text: $draft
      )
        .textFieldStyle(.roundedBorder)
        .testID("turnField")
        .onSubmit(send)
      Button(
        "Send",
        systemImage: "arrow.up.circle.fill",
        action: send
      )
      .labelStyle(.iconOnly)
      .font(.title2)
      .disabled(!save.canSend(draft))
    }
    .padding()
    .background(.bar)
    .disabled(busy)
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

  private var problem: some View {
    Label(
      """
      Couldn’t finish that turn. It’s kept \
      up to its last saved step, so try \
      again.
      """,
      systemImage: "exclamationmark.triangle"
    )
    .foregroundStyle(.red)
    .wrapsText()
    .padding([.horizontal, .top])
    .fullWidth(.leading)
    .background(.bar)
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

  private var runner: TurnRunner {
    TurnRunner(
      narrator: SampleNarrator(),
      store: context
    )
  }

  private func send() {
    let message = draft
    guard campaign.save?.canSend(message)
      == true else { return }
    run {
      try await runner.play(
        message, in: campaign
      )
      draft = ""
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
      failed = await TurnRunner.fails(work)
      busy = false
    }
  }
}
