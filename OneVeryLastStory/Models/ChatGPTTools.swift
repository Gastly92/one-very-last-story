/// The narrator's tools and a change's
/// schema, as the Responses API takes
/// them, and the party, pools and skills
/// as prompts list them.
extension ChatGPT {
  /// `companions` and what each carries.
  static func party(
    _ companions: [Companion]
  ) -> String {
    let lines = companions.map {
      "\($0.name): " + items($0.items)
    }
    return lines.joined(separator: "; ")
  }

  /// The most characters of skills sent
  /// with a request (about a thousand
  /// tokens): the newest that fit.
  static let skillShare = 4000

  /// The character's pools and skills, as
  /// two lines of a sheet.
  static func powers(
    _ save: Save
  ) -> String {
    let pools = save.pools.map {
      "\($0.name) \($0.now)/\($0.full)"
    }
    let traits = fitting(
      save.traits.map(listed),
      in: skillShare
    )
    return """
      Pools: \(pools.joined(separator: ", "))
      Skills: \
      \(traits.joined(separator: "; "))
      """
  }

  /// One skill as the sheet lists it:
  /// its name, its kind and what a use
  /// takes, then its note.
  private static func listed(
    _ trait: Trait
  ) -> String {
    var facts = [trait.kind.rawValue]
    if let pool = trait.pool,
      let cost = trait.cost {
      facts.append("\(cost) \(pool)")
    }
    let head = facts.joined(separator: ", ")
    return """
      \(trait.name) (\(head)): \(trait.note)
      """
  }

  /// What the narrator is told about
  /// skills, pools and growth, within
  /// `instructions`.
  static let growth = """
    What the character can do is on the \
    sheet as skills: abilities they use, \
    skills they've trained and passives \
    that always hold. Some draw on a \
    pool, a reserve the story names (mana \
    for spells, stamina for feats, focus \
    for a surgeon's steady hands, charge \
    for a suit's systems, favors owed at \
    court, luck for a gambler) that \
    holds only so much and comes back \
    with rest. When the character uses \
    one, `spend` its cost from its `pool` \
    (as the `cost` of its `roll`, if it's \
    rolled). Never spend more than the \
    pool has: tell that they're too \
    spent for it instead. `restore` \
    pools as the \
    story's rest deserves: all of it for \
    a night's sleep, some for a breather. \
    Growth is yours to award, rarely and \
    only when the story earns it: `grow` \
    a pool to raise what it holds (a new \
    name starts a new pool, full), \
    `learn` a new skill, or a changed one \
    under its name, and `forget` one \
    that's lost. Not every character \
    needs pools.
    """

  /// One skill's schema (`ToolTrait`), for
  /// `learn`, `forget` and `begin`.
  static let skill = """
    {"type": "object", "properties": {
    "name": {"type": "string"},
    "kind": {"type": "string", "enum": [
    "ability", "skill", "passive"],
    "description": "an ability is used, \
    a skill is trained, a passive always \
    holds."},
    "note": {"type": "string",
    "description": "what it does, in a \
    sentence."},
    "pool": {"type": "string",
    "description": "the pool a use draws \
    on, if any."},
    "cost": {"type": "integer",
    "minimum": 1, "description": "how \
    much of the pool one use takes."}},
    "required": ["name"]}
    """

  /// The tools (`Tools`) as the Responses
  /// API takes them.
  static let tools = """
    [{"type": "function", "name": "roll",
    "description": "roll a d20 for an \
    action that could fail. Cost is what \
    the action takes whatever the roll.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "label": {"type": "string",
    "description": "what's attempted, in \
    the player's language."},
    "target": {"type": "integer",
    "minimum": 2, "maximum": 20},
    "cost": {"type": "array",
    "items": \(change)}},
    "required": ["action", "label",
    "target"]}},
    {"type": "function", "name": "change",
    "description": "change the character \
    for an action.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string"},
    "effects": {"type": "array",
    "items": \(change)}},
    "required": ["action", "effects"]}},
    {"type": "function", "name": "finish",
    "description": "end the turn.",
    "parameters": {"type": "object",
    "properties": {
    "suggestions": {"type": "array",
    "maxItems": 4,
    "items": {"type": "string"}},
    "summary": {"type": "string",
    "description": "the turn in a \
    sentence or two, for the story's \
    memory."},
    "met": {"type": "array",
    "description": "people, animals and \
    important things this turn introduced \
    or changed, for the journal.",
    "items": \(figure)}},
    "required": ["suggestions",
    "summary"]}}]
    """

  /// One change's schema (`ToolEffect`),
  /// for the narrator's and the reviewer's
  /// tools.
  static let change = """
    {"type": "object", "properties": {
    "kind": {"type": "string", "enum": [
    "add", "use", "hurt", "heal",
    "shield", "shed",
    "move", "join", "leave", "spend",
    "restore", "grow", "learn",
    "forget", "describe", "limit"]},
    "amount": {"type": "integer",
    "minimum": 1, "description": "for \
    add, use, hurt, heal, shield, spend, \
    restore and grow."},
    "layer": {"type": "string",
    "description": "for shield and shed: \
    the layer's name. On hurt or heal: \
    the one layer it goes to; leave out \
    for harm to come off the outermost \
    layer in, and mending to fill the \
    innermost out."},
    "item": {"type": "string",
    "description": "for add, use, move \
    and describe. Money is items, named \
    for what it is: gold, dollars, \
    credits."},
    "note": {"type": "string",
    "description": "for describe: what \
    the item is and can do, in a \
    sentence."},
    "weight": {"type": "number",
    "minimum": 0, "description": "for \
    describe: what one of the item \
    weighs. For limit: how much the \
    character can carry by themselves."},
    "holds": {"type": "number",
    "minimum": 0, "description": "for \
    describe: how much more the \
    character can carry with the item."},
    "zero": {"type": "string", "enum": [
    "none", "weight", "holds", "both"],
    "description": "for describe: which \
    of weight and holds are now exactly \
    zero, like a bag torn open (holds). \
    A zero not named here is ignored. \
    Otherwise none."},
    "place": {"type": "string",
    "description": "only for move: where \
    the item is now, as the story says, \
    like in your hand or balanced on your \
    head. Leave out when it goes back in \
    the pack."},
    "who": {"type": "string",
    "description": "a companion's name: \
    for join and leave, and on add, use, \
    move or describe when the thing is \
    theirs. \
    Leave out for the character's own \
    things, and on spend, restore, grow, \
    learn and forget."},
    "pool": {"type": "string",
    "description": "for spend, restore \
    and grow: the pool's name."},
    "skill": \(skill)},
    "required": ["kind"]}
    """
}
