import SwiftUI

/// The box for a turn or an answer, drawn
/// as a card so it stands out under the
/// story: two lines tall, growing as the
/// player writes, up to six, with Send in
/// its corner. Leaving the screen puts the
/// keyboard away: coming back with it up,
/// the box sat hidden under it.
struct TurnBox: View {
  private let prompt: LocalizedStringKey
  @Binding private var text: String
  private let canSend: Bool
  private let send: () -> Void
  @FocusState private var typing: Bool

  var body: some View {
    HStack(alignment: .bottom) {
      TextField(
        prompt, text: $text, axis: .vertical
      )
      .lineLimit(2...6)
      .focused($typing)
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
    .padding(.leading, 16)
    .padding([.vertical, .trailing], 12)
    .background(card, in: shape)
    .overlay {
      shape.stroke(.tint.opacity(0.5))
    }
    .shadow(
      color: .black.opacity(0.15),
      radius: 6,
      y: 2
    )
    .padding()
    .background(.bar)
    .onDisappear { typing = false }
  }

  /// A list row's color: lighter than the
  /// page in light and dark mode.
  private var card: Color {
    Color(.secondarySystemGroupedBackground)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: 24)
  }

  init(
    prompt: LocalizedStringKey,
    text: Binding<String>,
    canSend: Bool,
    send: @escaping () -> Void
  ) {
    self.prompt = prompt
    _text = text
    self.canSend = canSend
    self.send = send
  }
}
