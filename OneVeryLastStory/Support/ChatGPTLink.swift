import Foundation
import Observation

/// Settings' ChatGPT sign-in: who's signed
/// in, the model turns use, signing in
/// through the browser, and signing out.
@MainActor
@Observable
final class ChatGPTLink {
  /// Opens ChatGPT's sign-in page; returns
  /// or throws once the page is closed (or
  /// the task is cancelled).
  typealias Browse = @MainActor (URL)
    async throws -> Void

  private(set) var session: Session?
  private(set) var isBusy = false
  private(set) var problem: SignInProblem?
  /// The models to pick from, once looked
  /// up.
  private(set) var models: [ListedModel]
  /// The picked model's slug, if any.
  private var picked: String?
  /// Counts the times the sign-in went, so
  /// a model lookup that comes back after
  /// the account changed is dropped.
  private var generation = 0
  private let account: ChatGPTAccount
  private let defaults: UserDefaults

  init(
    account: ChatGPTAccount,
    defaults: UserDefaults,
    problem: SignInProblem?,
    models: [ListedModel]
  ) {
    self.account = account
    self.defaults = defaults
    self.problem = problem
    self.models = models
    picked = defaults.string(
      forKey: Narrators.modelKey
    )
    reconcile()
  }

  /// The slug of the model turns use: the
  /// picked one while it's listed, else
  /// the first.
  var model: String {
    models.pick(picked)
  }

  /// Picks the model turns use.
  func choose(_ slug: String) {
    picked = slug
    defaults.set(
      slug, forKey: Narrators.modelKey
    )
  }

  /// Signs in: opens the page with
  /// `browse`, and closes it once the
  /// answer comes back to the phone.
  func signIn(with browse: @escaping Browse)
    async {
    isBusy = true
    problem = nil
    defer { isBusy = false }
    do {
      let attempt = await account.attempt()
      let page = try attempt.page()
      let loopback = try Loopback()
      try await loopback.start()
      let visit = Task {
        try await browse(page)
      }
      let answer = Task {
        let url = try await loopback
          .callback()
        visit.cancel()
        return url
      }
      let closed = await visit.result
      answer.cancel()
      guard let url = try? await answer.value
      else {
        problem = closed.problem
        return
      }
      try await account.finish(url, attempt)
      session = account.session
      await loadModels()
    } catch {
      problem = SignInProblem(error)
    }
  }

  /// Signs out, forgetting the models and
  /// the pick (the next account may list
  /// others).
  func signOut() async {
    isBusy = true
    defer { isBusy = false }
    forget()
    let confirmed = await account.signOut()
    session = nil
    problem = confirmed ? nil : .unconfirmed
  }

  /// Looks up the models, keeping the last
  /// ones found if it can't (and catching
  /// up if the sign-in ended). Settings
  /// stays usable meanwhile, so a lookup
  /// that comes back after a sign-out (and
  /// maybe a sign-in to another account)
  /// is dropped.
  func loadModels() async {
    let started = generation
    let found = try? await account.models()
    reconcile()
    guard generation == started,
      let found
    else {
      return
    }
    models = found
  }

  /// Shows the sign-in as it's kept. Once
  /// it's gone (signed out, or refused for
  /// good on a refresh, even one a turn
  /// started), the models and the pick go
  /// too; a passing failure keeps them.
  private func reconcile() {
    session = account.session
    guard session == nil else {
      return
    }
    forget()
  }

  private func forget() {
    generation += 1
    models = []
    picked = nil
    defaults.removeObject(
      forKey: Narrators.modelKey
    )
  }
}

private extension Result {
  /// What Settings says about how the page
  /// closed.
  var problem: SignInProblem? {
    guard case .failure(let error) = self
    else {
      return nil
    }
    return SignInProblem(error)
  }
}
