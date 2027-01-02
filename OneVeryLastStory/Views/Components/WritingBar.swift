import SwiftUI

/// Says what the turn being played waits
/// for, pinned under a story's screen.
struct WritingBar: View {
  let play: LiveTurn

  var body: some View {
    Text(play.note)
      .foregroundStyle(.secondary)
      .wrapsText()
      .padding()
      .fullWidth()
      .background(.bar)
  }
}

/// Shows `WritingBar` while a turn of
/// `campaign` is played.
private struct Writing: ViewModifier {
  @Environment(Desk.self)
  private var desk

  let campaign: Campaign

  init(campaign: Campaign) {
    self.campaign = campaign
  }

  func body(content: Content) -> some View {
    let play = desk.turn(of: campaign)
    content.safeAreaInset(edge: .bottom) {
      if play.isBusy {
        WritingBar(play: play)
      }
    }
  }
}

extension View {
  /// Says so under the screen while a turn
  /// of `campaign` is played.
  func showsWriting(
    _ campaign: Campaign
  ) -> some View {
    modifier(Writing(campaign: campaign))
  }
}
