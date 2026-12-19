import AuthenticationServices
import SwiftUI

/// Settings' narrator section: Sign in with
/// ChatGPT, and once signed in, who's
/// signed in, the model turns use, Manage
/// usage and Sign Out.
struct ChatGPTSection: View {
  @Environment(\.webAuthenticationSession)
  private var browser

  let link: ChatGPTLink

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
      await link.loadModels()
    }
  }

  @ViewBuilder
  private func signedIn(
    as session: Session
  ) -> some View {
    LabeledContent(
      "Signed in as", value: session.name
    )
    if !link.models.isEmpty {
      Picker("Model", selection: model) {
        ForEach(
          link.models, id: \.slug
        ) {
          Text($0.displayName).tag($0.slug)
        }
      }
    }
    UsageLink()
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
        ChatGPT writes each new adventure \
        and plays each turn on your plan. \
        Both count toward the same usage \
        limits as your other ChatGPT apps. \
        A new adventure sends your idea to \
        OpenAI, and each turn sends the \
        story so far and your character.
        """)
    }
  }

  /// The picked model.
  private var model: Binding<String> {
    Binding {
      link.model
    } set: {
      link.choose($0)
    }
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
