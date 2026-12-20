import SwiftUI

/// How many suggested actions a turn shows,
/// and the narrator's ChatGPT sign-in.
struct SettingsView: View {
  @AppStorage private var suggestions: Int
  @State private var link: ChatGPTLink

  /// `problem`: what the sign-in shows
  /// first (for screenshots of one);
  /// `models`: the models it shows before
  /// looking them up.
  init(
    defaults: UserDefaults,
    account: ChatGPTAccount,
    problem: SignInProblem?,
    models: [ListedModel]
  ) {
    _link = State(
      initialValue: ChatGPTLink(
        account: account,
        defaults: defaults,
        problem: problem,
        models: models
      )
    )
    _suggestions = AppStorage(
      wrappedValue: Suggestions.standard,
      Suggestions.key,
      store: defaults
    )
  }

  var body: some View {
    Form {
      ideas
      ChatGPTSection(link: link)
    }
    .navigationTitle("Settings")
  }

  /// How many suggested actions a turn
  /// shows.
  private var ideas: some View {
    Section {
      Picker(
        "Suggested actions",
        selection: $suggestions
      ) {
        Text("Off").tag(0)
        ForEach(
          1...Suggestions.most, id: \.self
        ) {
          Text($0, format: .number).tag($0)
        }
      }
    } footer: {
      Text("""
        Ideas for your next turn: tap one \
        to play it, or touch and hold to \
        edit it first. You can always type \
        your own.
        """)
    }
  }
}
