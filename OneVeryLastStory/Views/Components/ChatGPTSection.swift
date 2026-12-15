import AuthenticationServices
import SwiftUI

/// Settings' narrator section: Sign in with
/// ChatGPT, and once signed in, who's
/// signed in, the live narrator's switch
/// and Sign Out.
struct ChatGPTSection: View {
  @Environment(\.webAuthenticationSession)
  private var browser
  @AppStorage private var live: Bool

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
        LabeledContent(
          "Signed in as", value: session.name
        )
        Toggle("Live narrator", isOn: $live)
        Button(
          "Sign Out", role: .destructive
        ) {
          signOut()
        }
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
  }

  @ViewBuilder
  private var footer: some View {
    if let problem = link.problem {
      Text(problem.message)
        .foregroundStyle(.red)
    } else {
      Text("""
        The live narrator plays turns on \
        your ChatGPT plan. Each turn sends \
        the story so far and your character \
        to OpenAI.
        """)
    }
  }

  private func signIn() {
    let web = browser
    let browse: ChatGPTLink.Browse = {
      _ = try await web.authenticate(
        using: $0,
        callbackURLScheme: SignIn.scheme,
        preferredBrowserSession: .shared
      )
    }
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
