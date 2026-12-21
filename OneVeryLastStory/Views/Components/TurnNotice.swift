import SwiftUI

/// Why the last try at a turn stopped,
/// with the error itself when that's all
/// that's known.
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

  private var message: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(problem.message)
      if let detail = problem.detail {
        Text(detail)
          .font(.footnote)
          .lineLimit(4)
          .testID("errorDetails")
      }
    }
  }
}
