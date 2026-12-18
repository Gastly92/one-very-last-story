import SwiftUI

/// Shown in an adventure once, before
/// ChatGPT plays its first turn there: turns
/// use the player's plan and send the story
/// to OpenAI (see `Narrators.needsNotice`).
/// Continue carries on; Manage usage opens
/// the plan's usage in ChatGPT.
struct PlanNotice: View {
  let carryOn: () -> Void

  var body: some View {
    VStack(spacing: 12) {
      Text("""
        ChatGPT plays each turn on your \
        plan. Turns count toward the same \
        usage limits as your other ChatGPT \
        apps, and each sends the story so \
        far and your character to OpenAI.
        """)
        .wrapsText()
      HStack(spacing: 20) {
        Button("Continue", action: carryOn)
          .buttonStyle(.borderedProminent)
        UsageLink()
      }
    }
    .padding()
    .fullWidth()
    .background(.bar)
  }
}

/// Opens the plan's usage in ChatGPT
/// (shared with the player's other ChatGPT
/// apps).
struct UsageLink: View {
  var body: some View {
    if let usage = try? ChatGPT.url(
      ChatGPT.usage
    ) {
      Link(
        "Manage usage", destination: usage
      )
    }
  }
}
