@testable import OneVeryLastStory
import XCTest

/// People who hide gold, and gold one of
/// them gave, for tests.
struct PaidKit {
  private let kit = PlaceKit()

  private func secret(
    _ item: String,
    _ count: Int,
    die: Int? = nil
  ) -> Secret {
    Secret(
      stack: Stack(item: item, count: count),
      target: 2,
      die: die
    )
  }

  /// Two here hide thirty gold each, the
  /// second with a trap of that name, and
  /// so does a spot.
  @MainActor
  func ready() throws -> Save {
    var save = try kit.save()
    var first = Companion(
      name: "First", items: []
    )
    first.secrets = [secret("gold", 30)]
    var payer = Companion(
      name: "Payer", items: []
    )
    payer.secrets = [
      secret("gold", 9, die: 4),
      secret("gold", 30), secret("key", 1),
    ]
    save.others = [first, payer]
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    save.world.places[slot].spots[0]
      .secrets = [secret("gold", 30)]
    return save
  }

  func gold(
    _ count: Int,
    from giver: String = "Payer"
  ) -> Payment {
    Payment(
      giver: giver,
      getter: "",
      item: "Gold",
      count: count
    )
  }
}
