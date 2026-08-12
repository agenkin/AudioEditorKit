//
//  AudioClipContext+Error.swift
//  AudioClipUtility
//
//  Created by 82Flex on 2024/12/20.
//

import Foundation

public extension AudioClipContext {
    enum Error: LocalizedError {
        case diskSpaceExhausted(requiredSpaceInBytes: Int64, availableSpaceInBytes: Int64)
        case invalidRange(start: TimeInterval, end: TimeInterval)

        public var errorDescription: String? {
            switch self {
            case let .diskSpaceExhausted(requiredSpaceInBytes, availableSpaceInBytes):
                let arg1 = AudioClipContext.fileSizeFormatter.string(fromByteCount: requiredSpaceInBytes - availableSpaceInBytes)
                let arg2 = AudioClipContext.fileSizeFormatter.string(fromByteCount: availableSpaceInBytes)
                return String(localized: "Another \(arg1) is required to continue editing. Available capacity is \(arg2).", bundle: .module)
            case let .invalidRange(start, end):
                return String(localized: "Specified range from \(start) to \(end) is invalid.", bundle: .module)
            }
        }
    }

    func checkDiskSpace(requiredSpaceInBytes: Int64) throws {
        let availableSpaceInBytes = Self.availableCapacityForImportantUsage
        guard availableSpaceInBytes >= requiredSpaceInBytes else {
            throw Error.diskSpaceExhausted(
                requiredSpaceInBytes: requiredSpaceInBytes,
                availableSpaceInBytes: availableSpaceInBytes
            )
        }
    }

    private static let fileSizeFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter
    }()

    /// Space available for an edit the user asked for.
    ///
    /// Deliberately the *important* usage budget, not the opportunistic one.
    /// Opportunistic capacity is what the system is willing to lend to
    /// discretionary content — background prefetch, reclaimable caches — and
    /// it reaches zero long before the volume is full, because iOS holds
    /// purgeable space back from it. Measuring an edit against that budget
    /// refuses to trim a one-minute recording on a device with gigabytes free.
    ///
    /// Falls back to plain available capacity when the important-usage value
    /// cannot be read: a resource query that fails says nothing about the
    /// volume, and answering zero would block every edit on the strength of it.
    private static var availableCapacityForImportantUsage: Int64 {
        guard let values = try? libraryDirectory.resourceValues(
            forKeys: [
                .volumeAvailableCapacityForImportantUsageKey,
                .volumeAvailableCapacityKey,
            ]
        ) else { return .max }

        if let important = values.volumeAvailableCapacityForImportantUsage {
            return important
        }
        return values.volumeAvailableCapacity.map(Int64.init) ?? .max
    }
}
