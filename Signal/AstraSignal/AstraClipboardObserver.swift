//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import SignalServiceKit
import UIKit

/// AstraSignal P9: gives what the app has just copied an expiration date and/or keeps it on this device.
///
/// iOS posts `UIPasteboard.changedNotification` only while the app is active, so a change seen here is something
/// this app copied (Signal copies from more than 30 places; watching the pasteboard covers all of them, as in
/// AstraGram). The items are set again with the options; the change that causes is recognised by its change count.
final class AstraClipboardObserver {

    static let shared = AstraClipboardObserver()

    private var lastHandledChangeCount: Int?

    private init() {}

    func start() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pasteboardChanged),
            name: UIPasteboard.changedNotification,
            object: nil,
        )
    }

    @objc
    private func pasteboardChanged() {
        AssertIsOnMainThread()
        guard AppReadinessObjcBridge.isAppReady, UIApplication.shared.applicationState == .active else {
            return
        }
        let pasteboard = UIPasteboard.general
        guard pasteboard.changeCount != lastHandledChangeCount else {
            return
        }
        let (expire, localOnly) = SSKEnvironment.shared.databaseStorageRef.read { tx in
            (
                AstraSettingsStore.isClipboardExpireEnabled(tx: tx),
                AstraSettingsStore.isClipboardLocalOnlyEnabled(tx: tx),
            )
        }
        guard let options = AstraClipboard.pasteboardOptions(expire: expire, localOnly: localOnly, now: Date()) else {
            return
        }
        let items = pasteboard.items
        guard !items.isEmpty else {
            return
        }
        pasteboard.setItems(items, options: options)
        lastHandledChangeCount = pasteboard.changeCount
    }
}
