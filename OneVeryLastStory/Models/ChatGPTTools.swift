/// The narrator's tools and a change's
/// schema, as the Responses API takes
/// them, and the party as prompts list it.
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
    "move", "join", "leave"]},
    "amount": {"type": "integer",
    "minimum": 1, "description": "for \
    all but move."},
    "item": {"type": "string",
    "description": "for add, use and \
    move. Coins are items: gold is \
    gold."},
    "place": {"type": "string",
    "description": "only for move: where \
    the item is now, as the story says, \
    like in your hand or balanced on your \
    head. Leave out when it goes back in \
    the pack."},
    "who": {"type": "string",
    "description": "a companion's name: \
    for join and leave, and on add, use \
    or move when the thing is theirs. \
    Leave out for the character's own \
    things."}},
    "required": ["kind"]}
    """
}
