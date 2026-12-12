import SwiftUI

/// The character sheet: health, gold and
/// what they carry.
struct CharacterView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      Section {
        LabeledContent(
          "Health", value: save.healthLabel
        )
        LabeledContent("Gold") {
          Text(save.gold, format: .number)
        }
      }
      Section("Inventory") {
        ForEach(save.items) { stack in
          let count = stack.count
          LabeledContent(stack.name) {
            Text(count, format: .number)
          }
        }
      }
    }
    .navigationTitle("Character")
  }
}
