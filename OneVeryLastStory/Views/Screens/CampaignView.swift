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
/// Turns belong to the app (`LiveTurn`), so
/// one goes on when this screen closes.
/// Each step of a turn is saved as it
/// happens; an unfinished turn can be
/// finished, or dropped if nothing was
/// rolled. The reviewer's question waits
/// for the player's answer. After a death
/// it offers what's open (`Crossroads`),
/// and waits. A save that
/// can't be read shows an error and is left
/// alone.
struct CampaignView: View {
  @Environment(\.modelContext)
  private var context
  @Environment(\.chatGPT)
  private var chatGPT
  @Environment(Desk.self)
  private var desk
  @Environment(\.defaultMinListRowHeight)
  private var minRow
  @AppStorage private var count: Int
  /// Whether the plan notice was read (see
  /// `Narrators.needsNotice`).
  @AppStorage private var told: Bool
  /// The screen open from the toolbar.
  @State private var page: ToolbarPage?
  /// Whether the story's end is in view.
  @State private var isAtEnd = false

  let campaign: Campaign
  /// Where the picked model is kept (see
  /// `Narrators`).
  private let defaults: UserDefaults

  init(
    campaign: Campaign,
    defaults: UserDefaults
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
    .task(id: isReady) {
      if isReady {
        play.reopen(with: runner)
      }
    }
  }

  /// The story's turn, which goes on when
  /// this screen closes.
  private var play: LiveTurn {
    desk.turn(of: campaign)
  }

  private func playing(
    _ save: Save
  ) -> some View {
    let lines = save.story(
      writing: play.telling.words
    )
    let ideas = shown(save)
    return ScrollViewReader { proxy in
      story(save, lines, ideas)
        .modifier(
          EndKeeper(
            isAtEnd: isAtEnd,
            jump: proxy.show
          )
        )
        .safeAreaInset(edge: .bottom) {
          VStack(spacing: 0) {
            StoryJumps(
              lines: lines, jump: proxy.show
            )
            bar(save)
          }
        }
    }
    .toolbar {
      StoryToolbar(current: nil, open: open)
    }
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
        ForEach(lines) {
          StoryLine(
            line: $0,
            height: rowHeight,
            cards: play.cards
          )
        }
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
      if let roads = roads(save) {
        CrossroadsView(
          roads: roads, choose: take
        )
        .disabled(play.isBusy)
      }
      StoryEnd(isShown: $isAtEnd)
    }
    .thinRows()
    .defaultScrollAnchor(.bottom)
    // Dragging the story puts the
    // keyboard away.
    .scrollDismissesKeyboard(.immediately)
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
              play.draft = idea
            }
          }
          .frame(minHeight: rowHeight)
      }
    }
    .disabled(play.isBusy)
  }

  /// Pinned under the story: a problem, if
  /// the last try stopped, then that a turn
  /// is being played, or the player's next
  /// step (`next`).
  private func bar(
    _ save: Save
  ) -> some View {
    VStack(spacing: 0) {
      if let problem = play.problem {
        TurnNotice(problem: problem)
      }
      if play.isBusy {
        WritingBar(play: play)
      } else if save.pending != nil
        || !save.isOver
        || save.waiting != nil && !isReady {
        next(save)
      }
    }
  }

  private func input(
    _ prompt: LocalizedStringKey,
    _ save: Save
  ) -> some View {
    @Bindable var play = play
    return TurnBox(
      prompt: prompt,
      text: $play.draft,
      canSend: save.canSend(play.draft)
    ) {
      play.send(with: runner)
    }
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

  /// Opens a toolbar screen with the
  /// keyboard put away: left up, it came
  /// back on the way back and covered the
  /// turn box, with no way to close it.
  private func open(_ next: ToolbarPage) {
    Keyboard.dismiss()
    page = next
  }

  /// Plays a suggestion as it is.
  private func pick(_ idea: String) {
    run {
      try await $0.submit(
        idea, in: campaign
      )
    }
  }

  /// Goes on after a death as the player
  /// chose.
  private func take(_ path: Path) {
    run {
      try await $0.choose(
        path, in: campaign
      )
    }
  }

  private func resume() {
    play.resume(with: runner)
  }

  private func discard() {
    play.discard(with: runner)
  }

  /// Plays a turn's work.
  private func run(
    _ work: @escaping @MainActor (
      TurnRunner
    ) async throws -> Void
  ) {
    let runner = runner
    play.run(
      { try await work(runner) },
      with: runner
    )
  }
}

private extension CampaignView {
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
      isReady
    else { return [] }
    return Suggestions.shown(
      save.suggestions, count: count
    )
  }

  /// What the player can choose after a
  /// death, once turns can be played.
  func roads(_ save: Save) -> Crossroads? {
    save.pending == nil && isReady
      ? save.crossroads : nil
  }

  /// Whether turns can be played, and the
  /// plan notice was read.
  var isReady: Bool {
    canPlay && !needsNotice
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
      telling: play.telling,
      prank: Dice.d20
    )
  }
}
