import SwiftData
import SwiftUI

/// The adventures, oldest first: + writes
/// a new one from the player's idea (or
/// starts the sample) and opens it, a tap
/// opens one, and a long-press offers
/// Delete. The gear opens Settings.
struct CampaignListView: View {
  @Environment(\.modelContext)
  private var context
  @Query(sort: \Campaign.created)
  private var campaigns: [Campaign]
  @State private var path: [Campaign] = []
  @State private var pitching = false

  let notifier: any Notifier
  let defaults: UserDefaults
  let account: ChatGPTAccount

  init(
    notifier: any Notifier,
    defaults: UserDefaults,
    account: ChatGPTAccount
  ) {
    self.notifier = notifier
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
          "No adventures yet",
          systemImage: "book.closed",
          description: Text("""
            Tap + to write one from your \
            idea, or to play the sample.
            """)
        )
      }
    }
    .navigationTitle("Adventures")
    .navigationDestination(
      for: Campaign.self
    ) {
      CampaignView(
        campaign: $0, defaults: defaults
      )
    }
    .toolbar { toolbar }
  }

  private func row(
    _ campaign: Campaign
  ) -> some View {
    NavigationLink(value: campaign) {
      Text(campaign.title)
    }
    .contextMenu {
      Button(
        "Delete",
        systemImage: "trash",
        role: .destructive
      ) {
        context.delete(campaign)
      }
    }
  }

  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .topBarLeading) {
      NavigationLink {
        SettingsView(
          notifier: notifier,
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
        "New adventure",
        systemImage: "plus"
      ) {
        pitching = true
      }
    }
  }
}
