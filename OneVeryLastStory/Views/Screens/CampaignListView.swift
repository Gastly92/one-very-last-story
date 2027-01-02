import SwiftData
import SwiftUI

/// The adventures, oldest first: + writes
/// a new one from the player's idea (or
/// its own) and opens it, a tap
/// opens one, and a long-press offers
/// Rename and Delete. One whose turn is
/// being played says so. The gear opens
/// Settings.
struct CampaignListView: View {
  @Environment(\.modelContext)
  private var context
  @Environment(Desk.self)
  private var desk
  @Query(sort: \Campaign.created)
  private var campaigns: [Campaign]
  @State private var path: [Campaign] = []
  @State private var pitching = false
  /// The story being renamed, and its new
  /// name as it's typed.
  @State private var renamed: Campaign?
  @State private var isRenaming = false
  @State private var name = ""

  let defaults: UserDefaults
  let account: ChatGPTAccount

  init(
    defaults: UserDefaults,
    account: ChatGPTAccount
  ) {
    self.defaults = defaults
    self.account = account
  }

  var body: some View {
    NavigationStack(path: $path) {
      list
    }
    .sheet(isPresented: $pitching) {
      NavigationStack {
        PitchView(defaults: defaults) {
          pitching = false
          path = [$0]
        }
      }
      .modelContext(context)
      .environment(\.chatGPT, account)
    }
  }

  private var list: some View {
    List(campaigns) { campaign in
      row(campaign)
    }
    .overlay {
      if campaigns.isEmpty {
        ContentUnavailableView(
          "No stories yet",
          systemImage: "book.closed",
          description: Text("""
            Tap + to write one from your \
            idea.
            """)
        )
      }
    }
    .navigationTitle("Stories")
    .navigationDestination(
      for: Campaign.self
    ) {
      CampaignView(
        campaign: $0, defaults: defaults
      )
    }
    .toolbar { toolbar }
    .alert(
      "Rename story",
      isPresented: $isRenaming,
      presenting: renamed
    ) { campaign in
      TextField("Name", text: $name)
      Button("Save") {
        campaign.rename(name)
      }
      Button("Cancel", role: .cancel) {
        isRenaming = false
      }
    }
  }

  private func row(
    _ campaign: Campaign
  ) -> some View {
    let play = desk.turn(of: campaign)
    return NavigationLink(value: campaign) {
      VStack(alignment: .leading) {
        Text(campaign.title)
        if play.isBusy {
          Text(play.note)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .contextMenu {
      Button(
        "Rename", systemImage: "pencil"
      ) {
        name = campaign.title
        renamed = campaign
        isRenaming = true
      }
      Button(
        "Delete",
        systemImage: "trash",
        role: .destructive
      ) {
        desk.close(campaign)
        context.delete(campaign)
      }
    }
  }

  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .topBarLeading) {
      NavigationLink {
        SettingsView(
          defaults: defaults,
          account: account,
          problem: nil,
          models: []
        )
      } label: {
        Label(
          "Settings",
          systemImage: "gear"
        )
      }
    }
    ToolbarItem(placement: .primaryAction) {
      Button(
        "New story",
        systemImage: "plus"
      ) {
        pitching = true
      }
    }
  }
}
