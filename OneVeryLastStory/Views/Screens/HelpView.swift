import SwiftUI

/// What the character screen's parts mean,
/// for whoever asks (since 0.19.0).
struct HelpView: View {
  var body: some View {
    List {
      harm
      skills
    }
    .navigationTitle("How this works")
  }

  @ViewBuilder
  private var harm: some View {
    Section("Layers") {
      Text("""
        Harm comes off the layer that \
        meets it, then the ones under it. \
        With nothing left in any, your \
        life hangs by a thread.
        """)
    }
    Section("Lasting harm") {
      Text("""
        It wears at you as time passes, \
        until the story ends it.
        """)
    }
    Section("Needs") {
      Text("""
        They grow as the story’s time \
        passes. Left too long, they wear \
        at you.
        """)
    }
  }

  @ViewBuilder
  private var skills: some View {
    Section("Pools") {
      Text("""
        Some abilities draw on a pool. It \
        comes back in its own way, and \
        grows as the story earns it.
        """)
    }
    Section("Skills") {
      Text("""
        A number is added to the die when \
        a roll leans on that skill. It \
        rises and falls with the story. \
        To work on a weakness, say how \
        you practice, or find a teacher.
        """)
    }
  }
}
