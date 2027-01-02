/// Where a thing shot or thrown with a roll
/// comes down (since 0.19.0): on what it's
/// aimed at if it hits, near it if not. The
/// app rolls for whether it's still whole,
/// so an arrow can be picked up again.
struct Landing: Equatable, Sendable {
  /// The most of one thing it rolls for; the
  /// rest are lost.
  static let most = 20
  /// A miss breaks it on a 1 of this many.
  static let miss = 6
  /// And a hit.
  static let hit = 2

  /// The thing, as the roll's cost has it.
  let item: String
  /// Who or what it's aimed at.
  var target: String?
  /// The spot a miss ends up in.
  var past: String?
  /// Whether it never breaks (a knife).
  let isSturdy: Bool

  /// How many of `count` are still whole.
  func whole(
    of count: Int,
    _ passed: Bool,
    cast: (Int) -> Int
  ) -> Int {
    guard !isSturdy else {
      return count
    }
    let sides = passed
      ? Self.hit : Self.miss
    return (0..<count)
      .filter { _ in cast(sides) > 1 }
      .count
  }

  /// Where it could end up, the likeliest
  /// first; `place` is the one at hand.
  func ends(
    _ passed: Bool,
    in place: String?
  ) -> [String] {
    [passed ? target : nil, past, place]
      .compactMap(\.self)
  }
}

/// What came down of a roll's cost: the
/// changes that put it there, and how many
/// broke.
struct Landed {
  var effects: [Effect] = []
  var broken: Stack?
}

extension Request {
  /// What its shots and throws would leave
  /// where there's no place made yet, so
  /// that it's made first.
  func leaving(on staged: Save) -> [Effect] {
    guard let landing,
      staged.world.here == nil
    else { return [] }
    let name = landing.past
      ?? landing.target ?? landing.item
    return [
      .ally(
        name,
        .add(item: landing.item, count: 1)
      ),
    ]
  }
}

extension Save {
  /// Brings down what `request` shot or
  /// threw, as its `rolls` came out, once
  /// its cost is paid here.
  func landing(
    _ request: Request,
    _ rolls: [Roll],
    cast: (Int) -> Int
  ) -> Landed {
    var done = Landed()
    guard let landing = request.landing
    else { return done }
    var sheet = self
    for effect in request.cost {
      guard let shot = Shot(effect),
        shot.item.folded
          == landing.item.folded
      else { continue }
      let passed = (
        rolls.first { $0.isBy(shot.who) }
          ?? rolls.first
      )?.passed == true
      let count = min(
        shot.count, Landing.most
      )
      let whole = landing.whole(
        of: count, passed, cast: cast
      )
      if whole < count {
        let lost = count - whole
          + (done.broken?.count ?? 0)
        done.broken = Stack(
          item: shot.item, count: lost
        )
      }
      guard whole > 0 else {
        continue
      }
      let ends = landing.ends(
        passed, in: world.here?.name
      )
      for end in ends {
        let fall = Effect.ally(
          end,
          .add(item: shot.item, count: whole)
        )
        if let next = try? sheet
          .applying([fall]) {
          sheet = next
          done.effects.append(fall)
          break
        }
      }
    }
    return done
  }
}

/// A thing a roll's cost uses, and whose it
/// was.
private struct Shot {
  var who: String?
  let item: String
  let count: Int

  init?(_ effect: Effect) {
    switch effect {
    case let .use(item, count):
      self.item = item
      self.count = count
    case let .ally(who, .use(item, count)):
      self.who = who
      self.item = item
      self.count = count
    default:
      return nil
    }
  }
}

private extension Roll {
  func isBy(_ name: String?) -> Bool {
    who?.lowercased() == name?.lowercased()
  }
}
