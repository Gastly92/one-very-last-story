import AuthenticationServices
import SwiftUI

/// Settings' narrator section: Sign in with
/// ChatGPT, and once signed in, who's
/// signed in, the model, the live
/// narrator's switch (which asks first),
/// a link to the plan's usage and Sign Out.
struct ChatGPTSection: View {
  @Environment(\.webAuthenticationSession)
  private var browser
  @AppStorage private var live: Bool
  @State private var asking = false

  let link: ChatGPTLink

  init(
    link: ChatGPTLink,
    defaults: UserDefaults
  ) {
    self.link = link
    _live = AppStorage(
      wrappedValue: false,
      Narrators.liveKey,
      store: defaults
    )
  }

  var body: some View {
    Section {
      if let session = link.session {
        signedIn(as: session)
      } else {
        Button("Sign in with ChatGPT") {
          signIn()
        }
      }
    } header: {
      Text("Narrator")
    } footer: {
      footer
    }
    .disabled(link.isBusy)
    .task {
      await link.loadModel()
    }
    .alert(
      "Use your ChatGPT plan for turns?",
      isPresented: $asking
    ) {
      Button("Turn On") {
        live = true
      }
      Button("Cancel", role: .cancel) {
        asking = false
      }
    } message: {
      Text("""
        Each turn sends the story so far \
        and your character to OpenAI, and \
        counts toward your ChatGPT plan’s \
        usage limits.
        """)
    }
  }

  @ViewBuilder
  private func signedIn(
    as session: Session
  ) -> some View {
    LabeledContent(
      "Signed in as", value: session.name
    )
    if let model = link.model {
      LabeledContent("Model", value: model)
    }
    Toggle("Live narrator", isOn: liveSwitch)
    if let usage = try? ChatGPT.url(
      ChatGPT.usage
    ) {
      Link(
        "Usage in ChatGPT",
        destination: usage
      )
    }
    Button(
      "Sign Out", role: .destructive
    ) {
      signOut()
    }
  }

  @ViewBuilder
  private var footer: some View {
    if let problem = link.problem {
      Text(problem.message)
        .foregroundStyle(.red)
    } else {
      Text("""
        The live narrator plays turns on \
        your ChatGPT plan. They count \
        toward the same usage limits as \
        your other ChatGPT apps, and each \
        sends the story so far and your \
        character to OpenAI.
        """)
    }
  }

  /// The live narrator's switch: turning
  /// it on asks first.
  private var liveSwitch: Binding<Bool> {
    Binding {
      live
    } set: {
      turn($0)
    }
  }

  private func turn(_ isOn: Bool) {
    asking = isOn
    live = isOn && live
  }

  private func signIn() {
    let browse = ChatGPTLink.browse(
      in: browser
    )
    Task {
      await link.signIn(with: browse)
    }
  }

  private func signOut() {
    Task {
      await link.signOut()
    }
  }
}
