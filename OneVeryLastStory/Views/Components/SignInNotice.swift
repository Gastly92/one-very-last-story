import SwiftUI

/// An adventure while signed out of
/// ChatGPT: ChatGPT plays every turn, so
/// the player signs in under Settings
/// first. An unfinished turn waits for that
/// too, and can still be dropped if nothing
/// was rolled.
struct SignInNotice: View {
  let pending: Pending?
  let discard: () -> Void

  var body: some View {
    VStack(spacing: 12) {
      if let pending,
        pending.question == nil {
        Text("""
          Your last turn didn’t finish. \
          Sign in with ChatGPT under \
          Settings to finish it.
          """)
          .wrapsText()
        if pending.rolls.isEmpty {
          Button(
            "Discard turn",
            role: .destructive,
            action: discard
          )
          .buttonStyle(.bordered)
        }
      } else {
        Text("""
          Sign in with ChatGPT under \
          Settings to play. ChatGPT plays \
          each turn on your plan.
          """)
          .wrapsText()
      }
    }
    .padding()
    .fullWidth()
    .background(.bar)
  }
}
