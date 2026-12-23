/// A journal entry as `finish` and the
/// narrator's `correct` write it. A kind
/// the app doesn't know is a thing.
struct ToolFigure: Codable {
  let name: String
  var kind: String?
  var note: String?
  var bond: String?

  var figure: Figure {
    Figure(
      name: name,
      kind: Figure.Kind(
        rawValue: kind ?? ""
      ) ?? .thing,
      note: note ?? "",
      bond: bond
    )
  }

  init(_ figure: Figure) {
    name = figure.name
    kind = figure.kind.rawValue
    note = figure.note
    bond = figure.bond
  }
}
