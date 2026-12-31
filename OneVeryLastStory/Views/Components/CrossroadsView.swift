import SwiftUI

/// What the player chooses once their
/// character died, under the story: a way
/// back, if there is one, whom to go on as,
/// or the end, which asks first.
struct CrossroadsView: View {
  @State private var isEnding = false

  let roads: Crossroads
  let choose: (Path) -> Void

  init(
    roads: Crossroads,
    choose: @escaping (Path) -> Void
  ) {
    self.roads = roads
    self.choose = choose
  }

  var body: some View {
    if let way = roads.way {
      Section("Find a way back") {
        WayDetails(way: way, time: way.time)
        choices(roads.tries)
      }
    }
    if !roads.heirs.isEmpty {
      Section {
        choices(roads.follows)
      } header: {
        Text("Go on as someone else")
      } footer: {
        Text("""
          You get what’s on their sheet. \
          \(roads.name) stays dead.
          """)
      }
    }
    Section {
      Button(
        "End the story here",
        role: .destructive
      ) {
        isEnding = true
      }
      .confirmationDialog(
        "End the story here?",
        isPresented: $isEnding,
        titleVisibility: .visible
      ) {
        Button(
          Path.end.label, role: .destructive
        ) {
          choose(.end)
        }
      }
    }
  }

  private func choices(
    _ paths: [Path]
  ) -> some View {
    ForEach(paths, id: \.self) { path in
      Button(path.label) { choose(path) }
    }
  }
}
