@testable import OneVeryLastStory
import XCTest

@MainActor
final class CampaignTests: XCTestCase {
  private let date = Date(
    timeIntervalSince1970: 0
  )

  func testSample() {
    let campaign = Campaign.sample(at: date)
    XCTAssertEqual(
      campaign.title, "The Watchtower"
    )
    XCTAssertEqual(campaign.created, date)
    XCTAssertEqual(
      campaign.save, Save.start()
    )
  }

  /// A save that can't be read (damaged, or
  /// from a newer version) reads as none,
  /// and the engine won't play it.
  func testUnreadableSave() {
    let campaign = Campaign.sample(at: date)
    campaign.data = SeedData.unreadable
    XCTAssertNil(campaign.save)
  }

  func testKeep() {
    let campaign = Campaign.sample(at: date)
    campaign.keep(SeedData.played())
    XCTAssertEqual(
      campaign.save, SeedData.played()
    )
  }
}
