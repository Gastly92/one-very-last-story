import SwiftUI

/// The terms of a way back from death: what
/// must be done, what it takes, how long
/// there is and what it leaves.
struct WayDetails: View {
  let way: Way
  let time: String

  var body: some View {
    Text(way.how)
    ForEach(way.things) {
      ItemRow(stack: $0)
    }
    LabeledContent("Time left", value: time)
    LabeledContent(
      "It leaves", value: way.mark
    )
  }
}
