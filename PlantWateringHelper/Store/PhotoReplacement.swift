import Foundation

/// Upload to a fresh object, commit its reference, then retire the old object.
/// A failed commit must never delete or overwrite the previous photo.
enum PhotoReplacement {
    static func save(newPath: String, oldPath: String?,
                     upload: () async throws -> Void,
                     setReference: () async throws -> Void,
                     remove: (String) async throws -> Void) async throws {
        do {
            try await upload()
        } catch {
            try? await remove(newPath)
            throw error
        }
        // A lost response can mean the reference committed despite an error. Keep both
        // objects until a later authoritative refresh rather than risk a broken reference.
        try await setReference()
        if let oldPath, oldPath != newPath { try? await remove(oldPath) }
    }
}
