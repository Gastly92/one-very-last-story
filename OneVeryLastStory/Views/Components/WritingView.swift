import SwiftUI

/// Shown while a new adventure is written:
/// each step, ticked off as it's reached,
/// so a long wait doesn't look like a
/// hang. `still` stops the pulse on the
/// step being done, for snapshots.
struct WritingView: View {
  let step: WritingStep
  let still: Bool

  var body: some View {
    List {
      Section {
        ForEach(
          WritingStep.allCases, content: row
        )
      } header: {
        Text("Writing your adventure")
      } footer: {
        Text("""
          This can take a minute. Keep the \
          app open.
          """)
      }
    }
  }

  private func row(
    _ part: WritingStep
  ) -> some View {
    let doing = part.isCurrent(step)
    return Label {
      Text(part.title)
        .fontWeight(doing ? .semibold : nil)
    } icon: {
      Image(
        systemName: part.symbol(at: step)
      )
      .symbolEffect(
        .pulse, isActive: doing && !still
      )
    }
    .foregroundStyle(
      part.rawValue > step.rawValue
        ? .secondary : .primary
    )
  }
}
