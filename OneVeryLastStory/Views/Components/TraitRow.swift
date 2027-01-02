import SwiftUI

/// A skill, an ability or a passive: its
/// name, its number on a badge, what a use
/// takes if it draws on a pool, its note and
/// the need weighing on it (`strain`), if it
/// has them.
struct TraitRow: View {
  let trait: Trait
  let strain: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack {
        Text(trait.name)
        Spacer()
        if let price = trait.price {
          Text(price)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        if let strength = trait.strength {
          Text(strength)
            .font(.subheadline.bold())
            .monospacedDigit()
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
              .quaternary, in: Capsule()
            )
        }
      }
      if !trait.note.isEmpty {
        SmallPrint(text: Text(trait.note))
      }
      if let strain {
        SmallPrint(text: Text(strain))
      }
    }
  }
}

/// Small print under a row's name.
struct SmallPrint: View {
  let text: Text

  var body: some View {
    text
      .font(.footnote)
      .foregroundStyle(.secondary)
  }
}
