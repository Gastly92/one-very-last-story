import SwiftData
import SwiftUI

/// Shows one screen (`ScreenID`): where the
/// app starts, and each screen state UI and
/// snapshot tests open directly.
struct ScreenHost: View {
  /// What the store-error screen shows in
  /// snapshots (UI tests open it through
  /// the real failure, in `AppLaunch`).
  private static let error =
    CocoaError(.fileWriteOutOfSpace)
      .localizedDescription

  let screen: ScreenID
  let notifier: any Notifier
  let defaults: UserDefaults
  /// The ChatGPT sign-in, for Settings and
  /// the narrator.
  let chatGPT: ChatGPTAccount

  init(
    screen: ScreenID,
    notifier: any Notifier,
    defaults: UserDefaults,
    chatGPT: ChatGPTAccount
  ) {
    self.screen = screen
    self.notifier = notifier
    self.defaults = defaults
    self.chatGPT = chatGPT
  }

  var body: some View {
    page.environment(\.chatGPT, chatGPT)
  }

  @ViewBuilder
  private var page: some View {
    switch screen {
    case .campaigns, .campaignsEmpty:
      CampaignListView(
        notifier: notifier,
        defaults: defaults,
        account: chatGPT
      )
    case .pitch, .pitchIdea, .pitchWriting,
      .pitchFailed, .pitchSignedOut,
      .pitchPlanNotice:
      PitchHost(
        screen: screen, defaults: defaults
      )
    case .campaign, .campaignFailed,
      .campaignPending, .campaignTelling,
      .campaignQuestion,
      .campaignUnreadable,
      .campaignSignedOut,
      .campaignSignedOutPending,
      .campaignPlanNotice:
      NavigationStack {
        FirstCampaign {
          CampaignView(
            campaign: $0,
            defaults: defaults,
            problem: screen.problem,
            playing: screen.isPlaying
          )
        }
      }
    case .character:
      NavigationStack {
        FirstCampaign {
          if let save = $0.save {
            CharacterView(save: save)
          }
        }
      }
    case .dice:
      NavigationStack {
        FirstCampaign {
          if let save = $0.save {
            DiceView(save: save)
          }
        }
      }
    case .settings, .settingsOn,
      .settingsSignedIn,
      .settingsSignInFailed:
      NavigationStack {
        SettingsView(
          notifier: notifier,
          defaults: defaults,
          account: chatGPT,
          problem: screen.signInProblem,
          models: screen.models
        )
      }
    case .storeError:
      StoreErrorView(details: Self.error)
    }
  }
}

/// A screen of the seeded campaign.
private struct FirstCampaign<Page: View>:
  View {
  @Query(sort: \Campaign.created)
  private var campaigns: [Campaign]

  let page: (Campaign) -> Page

  init(
    @ViewBuilder
    page: @escaping (Campaign) -> Page
  ) {
    self.page = page
  }

  var body: some View {
    ForEach(campaigns.prefix(1)) {
      page($0)
    }
  }
}

/// A new-adventure screen, opening what it
/// begins.
private struct PitchHost: View {
  @State private var opened: [Campaign] = []

  let screen: ScreenID
  let defaults: UserDefaults

  init(
    screen: ScreenID,
    defaults: UserDefaults
  ) {
    self.screen = screen
    self.defaults = defaults
  }

  var body: some View {
    NavigationStack(path: $opened) {
      PitchView(
        defaults: defaults,
        idea: screen.idea,
        problem: screen.pitchProblem,
        writing: screen == .pitchWriting
      ) {
        opened = [$0]
      }
      .navigationDestination(
        for: Campaign.self
      ) {
        CampaignView(
          campaign: $0, defaults: defaults
        )
      }
    }
  }
}
