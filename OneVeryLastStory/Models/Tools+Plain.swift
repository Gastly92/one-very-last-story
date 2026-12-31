import Foundation

extension ToolEffect {
  /// The kinds that take an amount.
  private static let counted: Set = [
    "add", "use", "heal", "shield",
    "spend", "restore", "grow", "enter",
  ]

  /// The change without what a model
  /// fills a field it doesn't use with:
  /// blank text (ChatGPT sends `"who": ""`
  /// on the character's own things), an
  /// amount on a kind that takes none,
  /// and on `describe` a zero weight or
  /// zero `holds` that `zero` doesn't
  /// name: it can't be told from one
  /// filled in. One `zero` names is zero,
  /// whatever number came with it.
  /// A field a kind doesn't take is still
  /// refused when it says something.
  var plain: Self {
    var read = self
    read.item = item?.said
    read.place = place?.said
    read.who = who?.said
    read.pool = pool?.said
    read.note = note?.said
    read.layer = layer?.said
    if !Self.counted.contains(kind) {
      read.amount = nil
    }
    if kind == "describe" {
      let meant = Zero(rawValue: zero ?? "")
      read.weight = meant?.weight == true
        ? 0 : weight?.some
      read.holds = meant?.holds == true
        ? 0 : holds?.some
    }
    return read
  }
}

/// Which of a description's numbers are
/// meant as zero: a model fills unused
/// numbers with zero, so a real one has
/// to be named.
enum Zero: String {
  case weight, holds, both

  var weight: Bool { self != .holds }
  var holds: Bool { self != .weight }

  /// What `detail` sets to zero, if
  /// anything.
  init?(_ detail: Detail) {
    let light = detail.weight == 0
    let empty = detail.holds == 0
    if light, empty {
      self = .both
    } else if light {
      self = .weight
    } else if empty {
      self = .holds
    } else {
      return nil
    }
  }
}

private extension Double {
  /// The number, or `nil` if it's zero.
  var some: Double? {
    self == 0 ? nil : self
  }
}

private extension String {
  /// The text, or `nil` if it's blank.
  var said: String? {
    let text = trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    return text.isEmpty ? nil : self
  }
}
