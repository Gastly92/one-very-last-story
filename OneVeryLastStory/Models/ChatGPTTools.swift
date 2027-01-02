/// The narrator's tools and a change's
/// schema, as the Responses API takes
/// them, and the pools and skills as
/// prompts list them.
extension ChatGPT {
  /// The most characters of skills sent
  /// with a request (about a thousand
  /// tokens): the newest that fit.
  static let skillShare = 4000

  /// The character's pools and skills, as
  /// two lines of a sheet: the pools as a
  /// need weighing on them leaves them, the
  /// skills with their own numbers.
  static func powers(
    _ save: Save
  ) -> String {
    let held = save.pools.map(save.weighed)
    let traits = fitting(
      save.traits.map(listed),
      in: skillShare
    )
    return """
      Pools: \(pools(held))
      Skills: \
      \(traits.joined(separator: "; "))
      """
  }

  /// One skill as the sheet lists it:
  /// its name, its kind, its number and
  /// what a use takes, then its note.
  static func listed(
    _ trait: Trait
  ) -> String {
    var facts = [trait.kind.rawValue]
    if let strength = trait.strength {
      facts.append(strength)
    }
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
    holds only so much and comes back in \
    its own way, noted beside it. When \
    the character uses \
    one, `spend` its cost from its `pool` \
    (as the `cost` of its `roll`, if it's \
    rolled). Never spend more than the \
    pool has: tell that they're too \
    spent for it instead. The app \
    refills what comes back by itself \
    (with sleep, at sunrise): never \
    `restore` it for that. `restore` \
    any other pool when the story does \
    what's noted beside it, or any at all \
    for a good reason of its own (a \
    potion, a gift). \
    Growth is yours to award, rarely and \
    only when the story earns it: `grow` \
    a pool to raise what it holds (a new \
    name starts a new pool, full: say in \
    `refill` how it comes back), \
    `learn` a new skill, or a changed one \
    under its name, and `forget` one \
    that's lost. Not every character \
    needs pools.
    """

  /// One skill's schema (`ToolTrait`), for
  /// `learn`, `forget`, `rate` and
  /// `begin`.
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
    much of the pool one use takes."},
    "bonus": {"type": "integer",
    "minimum": -5, "maximum": 10,
    "description": "what it adds to a \
    roll: 2 trained, 5 an expert, 10 a \
    legend, below 0 a weakness. For rate: \
    the new number. For learn on a skill \
    already there: leave out to keep its \
    number."}},
    "required": ["name"]}
    """

  /// The tools (`Tools`) as the Responses
  /// API takes them.
  static let tools = """
    [\(rollTool),
    \(searchTool),
    \(travelTool),
    \(gameTool),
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
    "description": "always four different \
    things the player might do next, \
    unless you're told to give none.",
    "items": {"type": "string"}},
    "summary": {"type": "string",
    "description": "the turn in a \
    sentence or two, for the story's \
    memory."},
    "met": {"type": "array",
    "description": "people, animals and \
    important things this turn introduced \
    or changed, for the journal.",
    "items": \(figure)},
    "blows": {"type": "array",
    "description": "the harm the turn \
    ends on, one for each person hurt. \
    Leave out if none.",
    "items": \(blow)},
    "play": {"type": "integer",
    "minimum": -5, "maximum": 5,
    "description": "with blows, if \
    nothing was rolled this turn: your \
    view of how the player plays it."},
    "fallen": {"type": "string",
    "description": "only once you're told \
    the character dies: their name, as \
    the story has it."}},
    "required": ["suggestions",
    "summary"]}}]
    """

  /// One change's schema (`ToolEffect`),
  /// for the narrator's and the reviewer's
  /// tools.
  static let change = """
    {"type": "object", "properties": {
    "kind": {"type": "string", "enum": [
    "add", "use", "heal",
    "afflict", "relieve",
    "shield", "shed",
    "move", "join", "leave", "enter",
    "spend",
    "restore", "grow", "learn",
    "forget", "rate", "describe",
    "limit", "need", "revive", "spot",
    "quest"]},
    "amount": {"type": "integer",
    "minimum": 1, "description": "for \
    add, use, heal, shield, spend, \
    restore and grow. To restore a need: \
    1 to \(Need.whole), how far it's met. \
    For enter: how many they are."},
    "layer": {"type": "string",
    "description": "for shield and shed: \
    the layer's name. On heal: the one \
    layer it goes to; leave out for it to \
    fill the innermost out."},
    "condition": \(condition),
    "item": {"type": "string",
    "description": "for add, use, move \
    and describe. Money is items, named \
    for what it is: gold, dollars, \
    credits."},
    "note": {"type": "string",
    "description": "for describe: what \
    the item is and can do, in a \
    sentence. For enter: who they are, \
    in a few words. For spot: what anyone \
    sees there."},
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
    "description": "someone's name, as \
    their sheet has it: for join, leave, \
    enter and revive, on add, use, move or \
    describe when the thing is theirs, on \
    learn, forget or rate when the skill \
    is, and on heal, shield or shed when \
    the layer is. A spot of the place is \
    named here too, for spot, add, use, \
    move and shed. Leave out for the \
    character's own, and on spend, \
    restore and grow."},
    "from": {"type": "string",
    "description": "only for add: who \
    gave it of their own accord, if it \
    wasn't on their sheet. What was there \
    takes a `use` and an add of its own."},
    "pool": {"type": "string",
    "description": "for spend, restore \
    and grow: the pool's name, or to \
    restore a need, the need's."},
    "need": \(need),
    "refill": \(refill),
    "quest": \(deed),
    "skill": \(skill)},
    "required": ["kind"]}
    """
}
