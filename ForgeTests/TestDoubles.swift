import Foundation
@testable import Forge

/// Records rest notifications instead of posting them.
@MainActor
final class SpyRestNotifier: RestNotifying {
    private(set) var scheduled: [Int] = []
    private(set) var cancelCount = 0

    func schedule(after seconds: Int) { scheduled.append(seconds) }
    func cancel() { cancelCount += 1 }
}

extension RestTimer {
    /// A timer that touches neither notifications nor Live Activities.
    @MainActor static func quiet() -> RestTimer {
        RestTimer(notifier: SpyRestNotifier(), presenter: NoRestActivity())
    }
}
