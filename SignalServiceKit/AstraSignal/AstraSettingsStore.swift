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

    // MARK: - P9: clipboard protection

    private static let clipboardExpireKey = "P9.clipboardExpire"
    private static let clipboardLocalOnlyKey = "P9.clipboardLocalOnly"

    /// What the app copies leaves the clipboard after `AstraClipboard.expiration`. Off by default, as in AstraGram.
    public static func isClipboardExpireEnabled(tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: clipboardExpireKey, tx: tx) ?? false
    }

    public static func setClipboardExpireEnabled(_ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: clipboardExpireKey, tx: tx)
    }

    /// What the app copies is not handed to the user's other devices (Universal Clipboard). Off by default.
    public static func isClipboardLocalOnlyEnabled(tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: clipboardLocalOnlyKey, tx: tx) ?? false
    }

    public static func setClipboardLocalOnlyEnabled(_ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: clipboardLocalOnlyKey, tx: tx)
    }

    // MARK: - O6: double tap action

    private static let doubleTapActionKey = "O6.doubleTapAction"

    /// Signal's own behaviour by default; an unknown stored value also falls back to it.
    public static func doubleTapAction(tx: DBReadTransaction) -> AstraDoubleTapAction {
        store.fetchValue(String.self, forKey: doubleTapActionKey, tx: tx).flatMap(AstraDoubleTapAction.init(rawValue:)) ?? .signalDefault
    }

    public static func setDoubleTapAction(_ action: AstraDoubleTapAction, tx: DBWriteTransaction) {
        store.writeValue(action.rawValue, forKey: doubleTapActionKey, tx: tx)
    }

    // MARK: - Ghost Mode (G2, G3, G6, G7, G8)

    /// Ghost Mode's switches. They only stop what this device sends; Signal's own switches stay on to see others'.
    public enum Ghost: String, CaseIterable {
        /// G2: read receipts are held instead of sent.
        case hideReadReceipts = "G2.ghostHideReadReceipts"
        /// G3: replying in a chat sends the read receipts held for it (AstraGram's markReadAfterSend).
        case readAfterReply = "G3.ghostReadAfterReply"
        /// G8: voice messages played and view-once media opened are not reported.
        case hideViewedReceipts = "G8.ghostHideViewedReceipts"
        /// G6: story views are not reported.
        case hideStoryViews = "G6.ghostHideStoryViews"
        /// G7: typing indicators are not sent.
        case hideTyping = "G7.ghostHideTyping"

        /// Only "read after reply" is on by default, as in AstraGram; it does nothing until read receipts are hidden.
        var defaultValue: Bool { self == .readAfterReply }
    }

    public static func isGhostEnabled(_ setting: Ghost, tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: setting.rawValue, tx: tx) ?? setting.defaultValue
    }

    public static func setGhostEnabled(_ setting: Ghost, _ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: setting.rawValue, tx: tx)
    }

    // MARK: - D1/D2: deleted messages

    private static let keepDeletedMessagesKey = "D1.keepDeletedMessages"

    /// Off by default: it keeps what someone else chose to delete, so it is the user's explicit choice.
    public static func isKeepDeletedMessagesEnabled(tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: keepDeletedMessagesKey, tx: tx) ?? false
    }

    public static func setKeepDeletedMessagesEnabled(_ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: keepDeletedMessagesKey, tx: tx)
    }

    // MARK: - V1: monochrome

    private static let monochromeKey = "V1.monochrome"

    /// Off by default. Read through AstraAppearance, which keeps it in memory for drawing.
    public static func isMonochromeEnabled(tx: DBReadTransaction) -> Bool {
        store.fetchValue(Bool.self, forKey: monochromeKey, tx: tx) ?? false
    }

    static func setMonochromeEnabled(_ isEnabled: Bool, tx: DBWriteTransaction) {
        store.writeValue(isEnabled, forKey: monochromeKey, tx: tx)
    }
}
