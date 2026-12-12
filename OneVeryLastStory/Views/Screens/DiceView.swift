import SwiftUI

/// Every d20 rolled in the adventure,
/// newest first.
struct DiceView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      Section {
        ForEach(save.rolls) { row($0) }
      } footer: {
        Text(save.rollSummary)
      }
    }
    .navigationTitle("Dice")
  }

  private func row(
    _ roll: RollRow
  ) -> some View {
    VStack(alignment: .leading) {
      Text(roll.title)
      Text(roll.detail)
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }
}
