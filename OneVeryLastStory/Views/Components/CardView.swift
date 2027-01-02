import SwiftUI

/// A roll, harm or a fall (`Card`): the die,
/// what it was for, the sums, and how it
/// came out. A new one rolls in, once.
struct CardView: View {
  @Environment(\.accessibilityReduceMotion)
  private var isStill
  @ScaledMetric private var size = 40.0
  /// Whether the die has come to rest.
  @State private var hasLanded: Bool

  private let card: Card
  /// Called as a new one starts to roll;
  /// `nil` for one that lies still.
  private let show: (() -> Void)?

  init(
    card: Card,
    show: (() -> Void)? = nil
  ) {
    self.card = card
    self.show = show
    _hasLanded = State(
      initialValue: show == nil
    )
  }

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      badge
        .rotationEffect(
          .degrees(hasLanded ? 0 : -540)
        )
        .scaleEffect(hasLanded ? 1 : 0.3)
      VStack(
        alignment: .leading, spacing: 4
      ) {
        ViewThatFits(in: .horizontal) {
          HStack {
            title
            Spacer()
            verdict
          }
          VStack(alignment: .leading) {
            title
            verdict
          }
        }
        if let detail = card.detail {
          SmallPrint(text: Text(detail))
        }
      }
    }
    .padding(10)
    .fullWidth(.leading)
    .background(
      Color(.tertiarySystemFill),
      in: RoundedRectangle(cornerRadius: 12)
    )
    // The line under it starts where it
    // does, not at its words.
    .alignmentGuide(
      .listRowSeparatorLeading
    ) {
      $0[.leading]
    }
    .accessibilityElement(children: .combine)
    .onAppear(perform: land)
  }

  private var title: some View {
    Text(card.title)
      .font(.subheadline.bold())
      .wrapsText()
  }

  /// The number on a die, or a picture.
  private var badge: some View {
    ZStack {
      if let die = card.die {
        Image(systemName: "hexagon.fill")
          .resizable()
          .scaledToFit()
          .foregroundStyle(
            tint.opacity(0.25)
          )
        Image(systemName: "hexagon")
          .resizable()
          .scaledToFit()
          .foregroundStyle(tint)
        Text(die)
          .font(.headline)
          .monospacedDigit()
      } else {
        Image(systemName: card.symbol)
          .font(.title2)
          .foregroundStyle(tint)
      }
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  @ViewBuilder
  private var verdict: some View {
    if let word = card.verdict {
      Text(word)
        .font(.caption.bold())
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(
          tint.opacity(0.25), in: Capsule()
        )
    }
  }

  private var tint: Color {
    switch card.tone {
    case .good:
      .green
    case .bad:
      .red
    case .plain:
      .gray
    }
  }

  /// Rolls a new one, unless the phone asks
  /// for less motion.
  private func land() {
    guard !hasLanded else {
      return
    }
    show?()
    withAnimation(
      isStill ? nil : .spring(
        duration: 0.9, bounce: 0.3
      )
    ) {
      hasLanded = true
    }
  }
}
