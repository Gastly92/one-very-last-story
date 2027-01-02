import ScreenJumps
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

  @State private var screen: ScreenID
  let defaults: UserDefaults
  /// The ChatGPT sign-in, for Settings and
  /// the narrator. A jump swaps in the
  /// new screen's own.
  @State private var chatGPT: ChatGPTAccount
  /// Every story's turns.
  @State private var desk: Desk
  /// For UI tests: hidden buttons, one a
  /// screen, that show it afresh without
  /// relaunching the app (`screenJumps`,
  /// from the template's package).
  let jumpable: Bool

  @Environment(\.modelContext)
  private var context

  init(
    screen: ScreenID,
    defaults: UserDefaults,
    chatGPT: ChatGPTAccount,
    jumpable: Bool
  ) {
    _screen = State(initialValue: screen)
    self.defaults = defaults
    _chatGPT = State(initialValue: chatGPT)
    _desk = State(
      initialValue: Desk(
        for: screen, defaults: defaults
      )
    )
    self.jumpable = jumpable
  }

  var body: some View {
    page
      .environment(\.chatGPT, chatGPT)
      .environment(desk)
      .screenJumps(
        jumpable,
        screen: $screen
      ) { target in
        try? AppLaunch.reset(
          context,
          defaults: defaults,
          for: target
        )
        chatGPT = target.account()
        desk = Desk(
          for: target, defaults: defaults
        )
      }
  }

  @ViewBuilder
  private var page: some View {
    switch screen {
    case .campaigns, .campaignsEmpty,
      .campaignsWriting:
      CampaignListView(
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
      .campaignUnreadable, .campaignEnded,
      .campaignLong, .campaignFallen,
      .campaignSignedOut,
      .campaignSignedOutPending,
      .campaignPlanNotice:
      NavigationStack {
        FirstCampaign {
          CampaignView(
            campaign: $0,
            defaults: defaults
          )
        }
      }
    case .character, .characterSeeking:
      NavigationStack {
        FirstCampaign {
          if let save = $0.save {
            CharacterView(save: save)
          }
        }
      }
    case .skills:
      NavigationStack {
        FirstCampaign {
          if let save = $0.save {
            SkillsView(save: save)
          }
        }
      }
    case .journal, .journalWriting:
      NavigationStack {
        FirstCampaign { campaign in
          if let save = campaign.save {
            JournalView(
              save: save, in: campaign
            )
          }
        }
      }
    case .turns:
      NavigationStack {
        FirstCampaign {
          TurnsView(campaign: $0)
        }
      }
    case .style:
      NavigationStack {
        FirstCampaign {
          if let save = $0.save {
            StyleView(save: save)
          }
        }
      }
    case .settings, .settingsSignedIn,
      .settingsSignInFailed:
      NavigationStack {
        SettingsView(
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
        problem: screen.pitchProblem,
        writing: screen == .pitchWriting,
        hint: 0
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
