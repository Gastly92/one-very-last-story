import SwiftUI

/// A screen opened from an adventure's
/// toolbar.
enum ToolbarPage: Hashable {
  case character, skills, journal, style
}

/// The screen a toolbar button opens.
struct ToolbarPageView: View {
  private let page: ToolbarPage
  private let save: Save
  private let campaign: Campaign

  var body: some View {
    switch page {
    case .character:
      CharacterView(save: save)
        .showsWriting(campaign)
    case .skills:
      SkillsView(save: save)
        .showsWriting(campaign)
    case .journal:
      JournalView(save: save, in: campaign)
    case .style:
      StyleView(save: save) {
        campaign.restyle($0)
      }
      .showsWriting(campaign)
    }
  }

  init(
    page: ToolbarPage,
    save: Save,
    in campaign: Campaign
  ) {
    self.page = page
    self.save = save
    self.campaign = campaign
  }
}

/// An adventure's toolbar: the character,
/// skills, journal and how the story is
/// told.
struct StoryToolbar: ToolbarContent {
  let open: (ToolbarPage) -> Void

  var body: some ToolbarContent {
    ToolbarItemGroup(
      placement: .primaryAction
    ) {
      Button(
        "Character", systemImage: "person"
      ) {
        open(.character)
      }
      Button(
        "Skills", systemImage: "sparkles"
      ) {
        open(.skills)
      }
      Button(
        "Journal", systemImage: "book"
      ) {
        open(.journal)
      }
      Button(
        "How it’s told",
        systemImage: "slider.horizontal.3"
      ) {
        open(.style)
      }
    }
  }
}
