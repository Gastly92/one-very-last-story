import SwiftUI

/// How the story is told: its tone, how
/// far its people go along with the
/// player, and how much is written a
/// turn (`Style`).
struct StylePickers: View {
  @Binding var tone: Style.Tone
  @Binding var will: Style.Will
  @Binding var length: Style.Length
  /// Under the pickers: when they count.
  let note: LocalizedStringKey

  var body: some View {
    Section {
      Picker("Tone", selection: $tone) {
        ForEach(Style.Tone.allCases) {
          Text($0.title)
        }
      }
      Picker(
        "Other characters", selection: $will
      ) {
        ForEach(Style.Will.allCases) {
          Text($0.title)
        }
      }
      Picker("Length", selection: $length) {
        ForEach(Style.Length.allCases) {
          Text($0.title)
        }
      }
    } header: {
      Text("How it’s told")
    } footer: {
      Text(note)
    }
  }
}
