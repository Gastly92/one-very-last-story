import SwiftData
import SwiftUI

/// A new adventure from the player's idea:
/// ChatGPT writes its opening, the
/// character and what they carry, and
/// Begin opens it. Surprise me has ChatGPT
/// come up with the idea too. Both follow
/// how the player wants it told
/// (`StylePickers`, kept for next time).
/// While it's written, the screen shows
/// each step (`WritingView`). Signed out,
/// it asks the player to sign in; signed
/// in, it says once that ChatGPT plays on
/// their plan.
/// The idea is kept as it's typed (see
/// `Opening.draftKey`), until it begins;
/// a surprise leaves it.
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
  @AppStorage private var tone: Style.Tone
  @AppStorage private var will: Style.Will
  @AppStorage private var pace: Style.Length
  @State private var problem: PitchProblem?
  @State private var writing: Bool
  @State private var step: WritingStep
  /// The idea shown in the empty box.
  @State private var hint: String

  /// Where the picked model is kept (see
  /// `Narrators`).
  private let defaults: UserDefaults
  /// Whether nothing moves (snapshots).
  private let still: Bool
  /// Opens the new adventure, once it's
  /// kept.
  private let begin: (Campaign) -> Void

  /// `writing`: an opening is being
  /// written (for screenshots of one).
  /// `hint`: which idea the empty box
  /// shows (`Ideas.pick`); any, if `nil`.
  init(
    defaults: UserDefaults,
    problem: PitchProblem? = nil,
    writing: Bool = false,
    hint: Int? = nil,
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
    let style = Style()
    _tone = AppStorage(
      wrappedValue: style.tone,
      Style.Tone.key,
      store: defaults
    )
    _will = AppStorage(
      wrappedValue: style.will,
      Style.Will.key,
      store: defaults
    )
    _pace = AppStorage(
      wrappedValue: style.length,
      Style.Length.key,
      store: defaults
    )
    _problem = State(initialValue: problem)
    _writing = State(initialValue: writing)
    _step = State(initialValue: .writing)
    _hint = State(
      initialValue: Ideas.pick(hint)
    )
    still = writing
    self.defaults = defaults
    self.begin = begin
  }

  var body: some View {
    Group {
      if writing {
        WritingView(step: step, still: still)
      } else {
        form
      }
    }
    .navigationTitle("New story")
    .navigationBarTitleDisplayMode(.inline)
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

  private var form: some View {
    Form {
      Section("Your idea") {
        field
      }
      StylePickers(
        tone: $tone,
        will: $will,
        length: $pace,
        note: """
          You can change these inside the \
          story, under How it’s told.
          """
      )
      Section {
        buttons
      } footer: {
        status
      }
      .listRowBackground(Color.clear)
      .listRowInsets(EdgeInsets())
      .listRowSeparator(.hidden)
    }
    .safeAreaInset(edge: .bottom) {
      if needsNotice {
        PlanNotice {
          Narrators.agree(defaults)
          told = true
        }
      }
    }
  }

  /// Begin, the main button, and Surprise
  /// me under it.
  @ViewBuilder
  private var buttons: some View {
    Button {
      write(idea)
    } label: {
      Text("Begin")
        .fullWidth()
    }
    .buttonStyle(.borderedProminent)
    .controlSize(.large)
    .disabled(!canBegin)
    Button {
      write("")
    } label: {
      Label(
        "Surprise me",
        systemImage: "sparkles"
      )
      .fullWidth()
    }
    .buttonStyle(.bordered)
    .controlSize(.large)
    .padding(.top, 8)
    .disabled(!canSurprise)
  }

  /// Where the idea is typed.
  private var field: some View {
    TextField(
      "Your idea",
      text: $idea,
      prompt: Text(hint),
      axis: .vertical
    )
    .lineLimit(3...6)
    .testID("pitch")
  }

  /// Under the buttons: what went wrong,
  /// or why it can't begin.
  @ViewBuilder
  private var status: some View {
    if let problem {
      VStack(alignment: .leading) {
        Text(problem.message)
        if let detail = problem.detail {
          Text(detail)
            .font(.caption)
            .testID("errorDetails")
        }
      }
      .padding(.top, 8)
    } else if !canWrite {
      Text("""
        Sign in with ChatGPT under Settings \
        to write your own story.
        """)
        .padding(.top, 8)
    }
  }

  /// Whether Begin can write the idea.
  private var canBegin: Bool {
    Opening.isIdea(idea) && canSurprise
  }

  /// Whether ChatGPT can write now, with
  /// or without an idea.
  private var canSurprise: Bool {
    canWrite && !needsNotice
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

  /// Has ChatGPT write `pitch`'s opening
  /// (its own idea, if there's none), told
  /// as picked, then opens it.
  private func write(_ pitch: String) {
    writing = true
    step = .asking
    problem = nil
    let style = Style(
      tone: tone, will: will, length: pace
    )
    let writer = Narrators.writer(
      access: chatGPT,
      defaults: defaults,
      style: style
    ) { step = $0 }
    let release = Stay.begin()
    Task {
      problem = await Opening.write(
        pitch,
        with: writer,
        style: style,
        at: now
      ) {
        idea = Opening.kept(
          idea, writing: pitch
        )
        context.insert($0)
        begin($0)
      }
      writing = false
      release()
    }
  }
}
