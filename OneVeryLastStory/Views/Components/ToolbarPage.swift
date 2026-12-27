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
    case .skills:
      SkillsView(save: save)
    case .journal:
      JournalView(save: save, in: campaign)
    case .style:
      StyleView(save: save) {
        campaign.restyle($0)
      }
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
