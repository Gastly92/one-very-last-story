/// Every screen (and screen state) in the
/// app. UI tests open each one directly with
/// `-uiTesting -showScreen <rawValue>` and
/// run the localization check on all of
/// them; snapshot tests show each one.
/// `ScreenHost` shows each case.
///
/// Also compiled into the UI test target
/// (see `project.yml`), so the tests always
/// loop over the full list. Adding a screen:
/// add a case here and show it in
/// `ScreenHost`; CI (`check-screens.sh`)
/// fails if a view in `Views/Screens/` isn't
/// shown there. `Sendable` is declared
/// here, in its own file, as Swift needs
/// for screen jumps (`Jumpable`, in
/// `ScreenState.swift`).
enum ScreenID: String, CaseIterable,
  Sendable {
  case campaigns, campaignsEmpty
  case campaignsWriting
  case pitch, pitchIdea, pitchWriting
  case pitchFailed, pitchSignedOut
  case pitchPlanNotice
  case campaign, campaignFailed
  case campaignPending, campaignTelling
  case campaignQuestion
  case campaignUnreadable, campaignEnded
  case campaignLong, campaignFallen
  case campaignSignedOut
  case campaignSignedOutPending
  case campaignPlanNotice
  case character, characterSeeking
  case skills, journal, journalWriting
  case style, turns
  case settings, settingsSignedIn
  case settingsSignInFailed
  case storeError
}
