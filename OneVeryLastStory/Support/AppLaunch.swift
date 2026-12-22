import Foundation
import SwiftData
import UserNotifications

/// What the app does at launch: read the
/// launch arguments, open the data store,
/// and set UI tests up. Kept out of the
/// `App` so it can be unit tested.
@MainActor
struct AppLaunch {
  /// The UserDefaults suite UI tests use, so
  /// every run starts clean.
  static let testSuite = "uiTesting"

  /// A store UI tests can keep across
  /// launches (`-keepData`).
  static let testStore = URL
    .documentsDirectory
    .appending(path: "uiTesting.store")

  let isUITesting: Bool
  /// The screen to start on: the campaigns,
  /// or in UI tests the one given with
  /// `-showScreen <id>`.
  let screen: ScreenID
  /// In UI tests, with `-screenJumps`:
  /// hidden buttons show any screen
  /// without relaunching (`ScreenHost`).
  let jumpable: Bool
  /// The opened store, or the error that
  /// stopped it from opening.
  let store:
    Result<ModelContainer, any Error>
  /// Where settings are kept.
  let defaults: UserDefaults
  /// The ChatGPT sign-in: in the Keychain,
  /// or in UI tests the screen's own.
  let chatGPT: ChatGPTAccount

  /// Opens the store as configured.
  typealias Opener = (ModelConfiguration)
    throws -> ModelContainer

  init(
    arguments args: [String],
    open: Opener = AppStore.open(_:)
  ) {
    let testing = args.contains("-uiTesting")
    isUITesting = testing
    if !testing {
      Self.dropReminder()
    }
    let id = args
      .drop { $0 != "-showScreen" }
      .dropFirst()
      .first
    let shown = testing
      ? id.flatMap(ScreenID.init(rawValue:))
      : nil
    screen = shown ?? .campaigns
    jumpable = testing
      && args.contains("-screenJumps")
    defaults = testing
      ? Self.cleanDefaults() : .standard
    chatGPT = testing
      ? screen.account() : Self.account()
    if shown == .storeError {
      // The store-error screen opens through
      // the real failure path (a full disk).
      store = .failure(
        CocoaError(.fileWriteOutOfSpace)
      )
    } else {
      let config = Self.configuration(args)
      store = Result { try open(config) }
    }
    guard testing else {
      return
    }
    screen.prepare(defaults)
    let flag = "-seedData"
    let seed = args.contains(flag)
      || screen.isSeeded
    guard seed,
      case .success(let container) = store
    else { return }
    SeedData.insert(
      into: container.mainContext,
      kind: screen.seed
    )
  }

  /// Empties `context` and UI tests'
  /// settings, then sets both up as a
  /// launch on `screen` does, so a jump
  /// (`ScreenHost`) shows the screen as a
  /// fresh launch would.
  static func reset(
    _ context: ModelContext,
    defaults: UserDefaults,
    for screen: ScreenID
  ) throws {
    let all = FetchDescriptor<Campaign>()
    for campaign in try context.fetch(all) {
      context.delete(campaign)
    }
    defaults.removePersistentDomain(
      forName: testSuite
    )
    screen.prepare(defaults)
    if screen.isSeeded {
      SeedData.insert(
        into: context, kind: screen.seed
      )
    }
    try context.save()
  }

  /// Where the store is: on disk normally.
  /// UI tests keep it in memory, or with
  /// `-keepData` in a file that outlasts a
  /// relaunch, which `-resetData` deletes
  /// first.
  static func configuration(
    _ args: [String]
  ) -> ModelConfiguration {
    guard args.contains("-uiTesting") else {
      return ModelConfiguration(
        isStoredInMemoryOnly: false
      )
    }
    guard args.contains("-keepData") else {
      return ModelConfiguration(
        isStoredInMemoryOnly: true
      )
    }
    if args.contains("-resetData") {
      AppStore.remove(testStore)
    }
    return ModelConfiguration(url: testStore)
  }

  /// Builds up to 0.5.8 could schedule a
  /// daily reminder. It's gone (0.5.9), so
  /// one still scheduled is dropped; this
  /// asks for no permission.
  private static func dropReminder() {
    UNUserNotificationCenter.current()
      .removeAllPendingNotificationRequests()
  }

  /// The ChatGPT sign-in in the Keychain.
  private static func account()
    -> ChatGPTAccount {
    ChatGPTAccount(
      vault: Keychain(service: keychain),
      transport: URLSession.shared,
      now: Date.init
    )
  }

  /// The Keychain service it's kept under.
  static let keychain =
    "com.gastly92.oneverylaststory.chatgpt"

  /// UI tests' settings, emptied.
  private static func cleanDefaults()
    -> UserDefaults {
    let suite = testSuite
    let clean = UserDefaults(
      suiteName: suite
    ) ?? .standard
    clean.removePersistentDomain(
      forName: suite
    )
    return clean
  }
}
