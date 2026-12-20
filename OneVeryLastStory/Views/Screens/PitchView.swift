import SwiftData
import SwiftUI

/// A new adventure from the player's idea:
/// ChatGPT writes its opening, the
/// character and what they carry, and
/// Begin opens it. Signed out, it asks the
/// player to sign in; signed in, it says
/// once that ChatGPT plays on their plan.
/// The sample adventure is a tap away.
/// The idea is kept as it's typed (see
/// `Opening.draftKey`), until it begins.
struct PitchView: View {
  @Environment(\.modelContext)
  private var context
  @Environment(\.now)
  private var now
  @Environment(\.chatGPT)
  private var chatGPT
  @Environment(\.dismiss)
  private var dismiss
  /// Whether the plan notice was read since
  /// it covered new adventures (see
  /// `Narrators.needsPitchNotice`).
  @AppStorage private var told: Bool
  /// The idea, as typed so far.
  @AppStorage private var idea: String
  @State private var problem: PitchProblem?
  @State private var writing: Bool

  /// Where the picked model is kept (see
  /// `Narrators`).
  private let defaults: UserDefaults
  /// Opens the new adventure, once it's
  /// kept.
  private let begin: (Campaign) -> Void

  /// `writing`: an opening is being
  /// written (for screenshots of one).
  init(
    defaults: UserDefaults,
    problem: PitchProblem? = nil,
    writing: Bool = false,
    begin: @escaping (Campaign) -> Void
  ) {
    _told = AppStorage(
      wrappedValue: false,
      Narrators.pitchNoticeKey,
      store: defaults
    )
    _idea = AppStorage(
      wrappedValue: "",
      Opening.draftKey,
      store: defaults
    )
    _problem = State(initialValue: problem)
    _writing = State(initialValue: writing)
    self.defaults = defaults
    self.begin = begin
  }

  var body: some View {
    Form {
      Section {
        TextField(
          """
          A lighthouse keeper who hears \
          the sea talk
          """,
          text: $idea,
          axis: .vertical
        )
        .lineLimit(3...6)
        .testID("pitch")
      } header: {
        Text("Your idea")
      } footer: {
        Text("""
          ChatGPT writes the opening, the \
          character and what they carry.
          """)
      }
      Section {
        Button("Begin", action: write)
          .disabled(!canBegin)
      } footer: {
        status
      }
      Section {
        Button("Play the sample adventure") {
          open(Campaign.sample(at: now))
        }
      }
    }
    .disabled(writing)
    .navigationTitle("New adventure")
    .navigationBarTitleDisplayMode(.inline)
    .safeAreaInset(edge: .bottom) {
      if needsNotice {
        PlanNotice {
          Narrators.agree(defaults)
          told = true
        }
      }
    }
    .interactiveDismissDisabled(writing)
    .toolbar {
      ToolbarItem(
        placement: .cancellationAction
      ) {
        Button("Cancel") {
          dismiss()
        }
        .disabled(writing)
      }
    }
  }

  /// Under Begin: what's happening, what
  /// went wrong, or why it can't begin.
  @ViewBuilder
  private var status: some View {
    if writing {
      Label(
        "Writing your adventure…",
        systemImage: "hourglass"
      )
    } else if let problem {
      Text(problem.message)
    } else if !canWrite {
      Text("""
        Sign in with ChatGPT under Settings \
        to write your own adventure.
        """)
    }
  }

  /// Whether Begin can write the idea.
  private var canBegin: Bool {
    Opening.isIdea(idea) && canWrite
      && !needsNotice
  }

  /// Whether ChatGPT can write (see
  /// `Narrators`).
  private var canWrite: Bool {
    Narrators.canPlay(
      access: chatGPT,
      defaults: defaults
    )
  }

  private var needsNotice: Bool {
    !told && Narrators.needsPitchNotice(
      access: chatGPT,
      defaults: defaults
    )
  }

  /// Has ChatGPT write the idea's opening,
  /// then opens it.
  private func write() {
    writing = true
    problem = nil
    let writer = Narrators.writer(
      access: chatGPT, defaults: defaults
    )
    Task {
      problem = await Opening.write(
        idea,
        with: writer,
        at: now,
        begin: open
      )
      writing = false
    }
  }

  /// Keeps `campaign` and opens it.
  private func open(_ campaign: Campaign) {
    context.insert(campaign)
    idea = ""
    begin(campaign)
  }
}
