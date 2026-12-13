import SwiftUI

/// The text box for a turn or an answer: it
/// grows as the player writes, up to five
/// lines, with Send beside it.
struct TurnBox: View {
  let prompt: LocalizedStringKey
  @Binding var text: String
  let canSend: Bool
  let send: () -> Void

  var body: some View {
    HStack(alignment: .bottom) {
      TextField(
        prompt, text: $text, axis: .vertical
      )
      .lineLimit(1...5)
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
      .background(
        .fill.tertiary,
        in: .rect(cornerRadius: 18)
      )
      .testID("turnField")
      Button(
        "Send",
        systemImage: "arrow.up.circle.fill",
        action: send
      )
      .labelStyle(.iconOnly)
      .font(.largeTitle)
      .disabled(!canSend)
    }
    .padding()
    .background(.bar)
  }
}
