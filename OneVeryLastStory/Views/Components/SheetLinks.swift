import SwiftUI

/// An adventure's toolbar: the character
/// sheet, skills, journal and dice.
struct SheetLinks: ToolbarContent {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some ToolbarContent {
    ToolbarItemGroup(
      placement: .primaryAction
    ) {
      NavigationLink {
        CharacterView(save: save)
      } label: {
        Label(
          "Character",
          systemImage: "person"
        )
      }
      NavigationLink {
        SkillsView(save: save)
      } label: {
        Label(
          "Skills", systemImage: "sparkles"
        )
      }
      NavigationLink {
        JournalView(save: save)
      } label: {
        Label(
          "Journal", systemImage: "book"
        )
      }
      NavigationLink {
        DiceView(save: save)
      } label: {
        Label("Dice", systemImage: "dice")
      }
    }
  }
}
