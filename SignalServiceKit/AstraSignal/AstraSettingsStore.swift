//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// AstraSignal's own settings (feature F0-1 in docs/DEVELOPMENT_ROADMAP.md).
///
/// Stored in Signal's encrypted database (GRDB over SQLCipher) in a collection of their own, so they never mix with
/// Signal's keys. They are local to this device: not synced through Storage Service, not sent to any server.
/// Each setting carries the AstraGram feature ID it belongs to.
public enum AstraSettingsStore {

    static let store = NewKeyValueStore(collection: "AstraSignalSettings")

    // MARK: - P8: strip link trackers

    private static let stripLinkTrackersKey = "P8.stripLinkTrackers"

    /// On by default, as in AstraGram: it changes only the link this device opens.
    public static func isStripLinkTrackersEnabled(tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: stripLinkTrackersKey, tx: tx) ?? true
    }

    public static func setStripLinkTrackersEnabled(_ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: stripLinkTrackersKey, tx: tx)
    }
}
