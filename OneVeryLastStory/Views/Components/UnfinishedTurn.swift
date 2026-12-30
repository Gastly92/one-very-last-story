import SwiftUI

/// Under the story when the last turn
/// didn't finish: finish it, or drop it
/// if nothing was rolled and no blow told
/// (`canDiscard`).
struct UnfinishedTurn: View {
  let canDiscard: Bool
  let resume: () -> Void
  let discard: () -> Void

  var body: some View {
    VStack(spacing: 12) {
      Text("""
        Your last turn didn’t finish. \
        Finish it to carry on.
        """)
        .wrapsText()
      HStack {
        Button("Finish turn", action: resume)
          .buttonStyle(.borderedProminent)
        if canDiscard {
          Button(
            "Discard turn",
            role: .destructive,
            action: discard
          )
          .buttonStyle(.bordered)
        }
      }
    }
    .padding()
    .fullWidth()
    .background(.bar)
  }
}
