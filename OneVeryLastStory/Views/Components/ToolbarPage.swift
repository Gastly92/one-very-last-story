import SwiftUI

/// A screen opened from an adventure's
/// toolbar.
enum ToolbarPage: Hashable {
  case character, journal, style
}

/// The screens an adventure's toolbar opens.
/// It stays on them, and swaps one for
/// another (since 0.19.0): back is always
/// the story.
struct ToolbarPageView: View {
  @State private var page: ToolbarPage

  private let save: Save
  private let campaign: Campaign

  var body: some View {
    shown
      .toolbar {
        StoryToolbar(current: page) {
          page = $0
        }
      }
  }

  @ViewBuilder
  private var shown: some View {
    switch page {
    case .character:
      CharacterView(save: save)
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
    _page = State(initialValue: page)
    self.save = save
    self.campaign = campaign
  }
}

/// An adventure's toolbar: the character,
/// the journal and how the story is told.
/// The `current` one's button is off.
struct StoryToolbar: ToolbarContent {
  let current: ToolbarPage?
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
      .disabled(current == .character)
      Button(
        "Journal", systemImage: "book"
      ) {
        open(.journal)
      }
      .disabled(current == .journal)
      Button(
        "How it’s told",
        systemImage: "slider.horizontal.3"
      ) {
        open(.style)
      }
      .disabled(current == .style)
    }
  }
}
