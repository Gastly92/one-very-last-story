import SwiftUI

/// Look around: asks ChatGPT for a picture
/// of where the story is, and shows it,
/// or why there's none. The picture isn't
/// kept once the screen closes, and a
/// request still running then is
/// cancelled.
struct LookView: View {
  @Environment(\.chatGPT)
  private var chatGPT
  @State private var look: Look
  /// How many pictures were asked for.
  @State private var asks = 0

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
        about
      }
      Section {
        Button(look.action, action: ask)
          .disabled(look.isPainting)
      }
      if let text = look.status {
        Section {
          Text(text)
          if let detail = look.detail {
            Text(detail)
              .font(.footnote)
              .testID("errorDetails")
          }
        }
        .foregroundStyle(.secondary)
      }
      if let picture = look.picture {
        Section {
          scene(picture)
        }
      }
    }
    .navigationTitle("Look around")
    .task(id: asks) {
      await paint()
    }
  }

  /// What a picture sends and costs.
  private var about: some View {
    Text("""
      Ask ChatGPT for a picture of \
      where you are. The story so far \
      and your journal are sent to \
      paint it, which uses more of \
      your ChatGPT plan than a turn \
      does. The app doesn’t keep the \
      picture once you leave this \
      screen.
      """)
      .foregroundStyle(.secondary)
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

  /// Asks for a picture.
  private func ask() {
    look = .painting
    asks += 1
  }

  /// Has ChatGPT paint the scene, once
  /// asked. The screen's own task: SwiftUI
  /// cancels the request when the screen
  /// closes, so none outlives it.
  private func paint() async {
    guard asks > 0 else {
      return
    }
    let painter = Narrators.painter(
      access: chatGPT, defaults: defaults
    )
    look = await Look.paint(
      save, with: painter
    )
  }
}
