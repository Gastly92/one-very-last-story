@testable import OneVeryLastStory
import SwiftData
import XCTest

/// Stored data survives app updates.
@MainActor
final class StoreTests: XCTestCase {
  /// A store file of this test's own.
  private let url = URL.temporaryDirectory
    .appending(path: UUID().uuidString)

  /// A store the first build wrote (models
  /// frozen in `SchemaV1`) opens in this
  /// version, through its migrations. Its
  /// sample items are dropped.
  func testVersion1StoreOpens() throws {
    defer { removeStore() }
    let created = Date(
      timeIntervalSince1970: 86_400
    )
    try autoreleasepool {
      let old = try ModelContainer(
        for: Schema(
          versionedSchema: SchemaV1.self
        ),
        configurations: ModelConfiguration(
          url: url
        )
      )
      old.mainContext.insert(
        SchemaV1.Item(
          title: "Groceries",
          created: created
        )
      )
      try old.mainContext.save()
    }

    let store = try AppStore.open(
      ModelConfiguration(url: url)
    )
    let all = try store.mainContext.fetch(
      FetchDescriptor<Campaign>()
    )
    XCTAssertTrue(all.isEmpty)
  }

  /// A deleted campaign is gone, so work in
  /// the background leaves its data alone;
  /// one never stored isn't.
  func testDeletedIsGone() throws {
    let store = try AppStore.open(
      ModelConfiguration(
        isStoredInMemoryOnly: true
      )
    )
    let context = store.mainContext
    let campaign = Campaign.sample(at: .now)
    XCTAssertFalse(campaign.isGone)
    context.insert(campaign)
    try context.save()
    XCTAssertFalse(campaign.isGone)
    context.delete(campaign)
    XCTAssertTrue(campaign.isGone)
    try context.save()
    XCTAssertTrue(campaign.isGone)
  }

  /// A campaign and its save survive closing
  /// and reopening the store. Keep a test
  /// like this for each released schema, as
  /// later versions add schemas.
  func testVersion2StoreOpens() throws {
    defer { removeStore() }
    let config = ModelConfiguration(url: url)
    let save = SeedData.played()
    try autoreleasepool {
      let old = try AppStore.open(config)
      let campaign = Campaign.sample(
        at: .now
      )
      campaign.keep(save)
      old.mainContext.insert(campaign)
      try old.mainContext.save()
    }
    let store = try AppStore.open(config)
    let all = try store.mainContext.fetch(
      FetchDescriptor<Campaign>()
    )
    XCTAssertEqual(all.map(\.save), [save])
  }

  /// The plan: version 1, then 2.
  func testPlan() {
    XCTAssertEqual(
      SchemaV2.versionIdentifier,
      Schema.Version(2, 0, 0)
    )
    XCTAssertEqual(
      Migrations.schemas.count, 2
    )
    XCTAssertEqual(
      Migrations.stages.count, 1
    )
  }

  private func removeStore() {
    AppStore.remove(url)
  }
}
