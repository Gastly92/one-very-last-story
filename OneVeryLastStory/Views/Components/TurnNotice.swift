import SwiftUI

/// Why the last try at a turn stopped.
struct TurnNotice: View {
  let problem: TurnProblem

  var body: some View {
    Label {
      message
    } icon: {
      warning
    }
    .foregroundStyle(.red)
    .wrapsText()
    .padding([.horizontal, .top])
    .fullWidth(.leading)
    .background(.bar)
  }

  private var warning: some View {
    Image(
      systemName: "exclamationmark.triangle"
    )
    .accessibilityHidden(true)
  }

  private var message: Text {
    switch problem {
    case .failed:
      Text("""
        Couldn’t finish that turn. It’s \
        kept up to its last saved step, so \
        try again.
        """)
    case .disputed:
      Text("""
        The story and the inventory check \
        don’t agree on what changed, so \
        nothing was saved. Try again, or \
        come back to it later.
        """)
    }
  }
}
