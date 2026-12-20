import SwiftUI

/// Shown once, before ChatGPT first writes
/// an adventure or plays a turn, whichever
/// comes first: both use the player's plan
/// and send their idea or the story to
/// OpenAI (see `Narrators.needsNotice`).
/// Continue carries on; Manage usage opens
/// the plan's usage in ChatGPT.
struct PlanNotice: View {
  let carryOn: () -> Void

  var body: some View {
    VStack(spacing: 12) {
      Text("""
        ChatGPT writes each new adventure \
        and plays each turn on your plan. \
        Both count toward the same usage \
        limits as your other ChatGPT apps. \
        A new adventure sends your idea to \
        OpenAI, and each turn sends the \
        story so far and your character.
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
