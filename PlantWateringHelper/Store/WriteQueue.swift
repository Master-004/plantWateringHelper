import Foundation

/// Serializes writes and reconciles only after the queue drains. A revision lets a
/// reload reject a snapshot if another optimistic edit arrived during its request.
@MainActor
final class WriteQueue {
    private(set) var revision = 0
    private(set) var pending = 0
    private var needsReconciliation = false
    private var tail: Task<Void, Never>?

    func enqueue(operation: @escaping () async throws -> Void,
                 onFailure: @escaping (Error) -> Void,
                 reconcile: @escaping () async -> Bool) {
        revision += 1
        pending += 1
        let previous = tail
        tail = Task {
            await previous?.value
            do { try await operation() }
            catch {
                needsReconciliation = true
                onFailure(error)
            }
            pending -= 1
            if pending == 0 && needsReconciliation {
                needsReconciliation = false
                if !(await reconcile()) { needsReconciliation = true }
            }
        }
    }

    func waitUntilFinished() async { await tail?.value }
}
