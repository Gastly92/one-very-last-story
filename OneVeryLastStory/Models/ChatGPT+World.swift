/// What the narrator is told about where
/// a story can be set and what it uses
/// for money, within `instructions`. The
/// rules' examples lean on no one kind of
/// story: with only swords and gold in
/// them, every story drifted medieval.
extension ChatGPT {
  static let world = """
    The story can be anywhere and any \
    time: past, present or future, real \
    or invented, magical or mundane. Take \
    its world, its things and the way \
    people speak from the story so far. \
    The examples in these rules are only \
    examples, drawn from many kinds of \
    story: never let them pull the story \
    toward theirs.
    """

  static let money = """
    Money is items like any other, named \
    for what the world uses (`gold` for \
    gold coins, `dollars`, `credits`, \
    `ration stamps`), one name for each \
    kind, kept as the sheet has it. What \
    a seller takes is up to the story \
    (most take money; a witch may want \
    rare mushrooms, a smuggler a favor, \
    a station quartermaster spare parts).
    """
}
