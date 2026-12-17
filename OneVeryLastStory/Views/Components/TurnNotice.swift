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
    Text(problem.message)
  }
}
