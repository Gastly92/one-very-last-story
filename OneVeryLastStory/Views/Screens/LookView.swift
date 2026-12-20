import SwiftUI

/// Look around: asks ChatGPT for a picture
/// of where the story is, and shows it,
/// or why there's none. The picture isn't
/// kept once the screen closes.
struct LookView: View {
  @Environment(\.chatGPT)
  private var chatGPT
  @State private var look: Look

  let save: Save
  /// Where the picked model is kept (see
  /// `Narrators`).
  private let defaults: UserDefaults

  /// `look`: what the screen shows first
  /// (for screenshots of each state).
  init(
    save: Save,
    defaults: UserDefaults,
    look: Look = .idle
  ) {
    self.save = save
    self.defaults = defaults
    _look = State(initialValue: look)
  }

  var body: some View {
    List {
      Section {
        Text("""
          Ask ChatGPT for a picture of \
          where you are. It uses more of \
          your ChatGPT plan than a turn \
          does, and isn’t kept once you \
          leave this screen.
          """)
          .foregroundStyle(.secondary)
      }
      if let picture = look.picture {
        Section {
          scene(picture)
        }
      }
      Section {
        Button(look.action, action: paint)
          .disabled(look.isPainting)
      } footer: {
        status
      }
    }
    .navigationTitle("Look around")
  }

  /// The picture, as wide as the screen.
  private func scene(
    _ picture: Data
  ) -> some View {
    Image(
      uiImage: UIImage(data: picture)
        ?? UIImage()
    )
    .resizable()
    .scaledToFit()
    .accessibilityLabel("The scene")
    .listRowInsets(EdgeInsets())
    .testID("scene")
  }

  /// Under the button: what's happening or
  /// what went wrong, and the error
  /// itself.
  @ViewBuilder
  private var status: some View {
    if let text = look.status {
      Text(text)
    }
    if let detail = look.detail {
      Text(detail)
        .testID("errorDetails")
    }
  }

  /// Has ChatGPT paint the scene.
  private func paint() {
    look = .painting
    let painter = Narrators.painter(
      access: chatGPT, defaults: defaults
    )
    Task {
      look = await Look.paint(
        save, with: painter
      )
    }
  }
}
