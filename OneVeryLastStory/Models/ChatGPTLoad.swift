/// What the character carries as prompts
/// list it: the load against the limit,
/// and what's known about each item.
extension ChatGPT {
  /// The most characters of item details
  /// sent with a request: the newest
  /// items' that fit.
  static let detailShare = 4000

  /// The character's load and items'
  /// details, as two lines of a sheet.
  static func load(
    _ save: Save
  ) -> String {
    let details = fitting(
      save.items.compactMap(detail),
      in: detailShare
    )
    return """
      Load: \(burden(save))
      Item details: \
      \(details.joined(separator: "; "))
      """
  }

  /// The load against the limit.
  private static func burden(
    _ save: Save
  ) -> String {
    let load = save.load.plain
    guard let room = save.room else {
      return "\(load), no limit"
    }
    let state = save.isEncumbered
      ? "encumbered" : "fine"
    return """
      \(load) of \(room.plain), \(state)
      """
  }

  /// One item's details: what one
  /// weighs, what it lets the character
  /// carry, and its note. `nil` if
  /// nothing is known.
  private static func detail(
    _ stack: Stack
  ) -> String? {
    var facts: [String] = []
    if let weight = stack.weight {
      facts.append("weighs \(weight.plain)")
    }
    if let holds = stack.holds {
      facts.append("holds \(holds.plain)")
    }
    if let note = stack.note {
      facts.append(note)
    }
    guard !facts.isEmpty else {
      return nil
    }
    let known = facts.joined(separator: ", ")
    return "\(stack.item): \(known)"
  }

  /// What the narrator is told about
  /// items' details and the load, within
  /// `instructions`.
  static let carrying = """
    Items have details: a note (what it \
    is, what it can do), a weight for \
    one of it, and for a pack, a belt \
    pouch, a handbag, a saddlebag, a tool \
    belt or a bag of holding, how much \
    more the character can carry with it \
    (`holds`). When the character gains \
    something new, `describe` it in the \
    same `change`, after its `add`: a \
    weight always (0.01 for a coin or a \
    banknote, 0.2 for a phone, 1 for a \
    dagger or a pistol, 2 for a laptop, 4 \
    for a coil of rope, 20 for a suit of \
    mail or a full toolbox), a note if \
    there's something to remember. If it \
    runs out, wears off or needs charging \
    (a cloak that hides them, a lantern, a \
    drug, a phone), the note always says \
    how long it lasts or how many uses it \
    has, and how it comes back, before the \
    character first uses it; keep to it. \
    `describe` again when the story \
    shows more about a thing. Details \
    don't travel with a thing handed \
    over: describe it again for whoever \
    has it now.

    The sheet's load is what everything \
    the character has weighs, against \
    what they can carry: their own \
    `limit` and what their things hold. \
    Nobody can carry everything. Before \
    the character takes something, \
    check it fits; if it doesn't, tell \
    that it's too much, and let them \
    drop, stow or hand something over \
    first. Over the limit they are \
    encumbered: slow, clumsy and soon \
    worn out, with harder rolls for \
    anything that takes a free body, \
    until the load is back under it. \
    Set `limit` only when the character \
    themselves changes (stronger, \
    injured; 0 if they can carry \
    nothing); a better pack is an item \
    that `holds` more.
    """
}
