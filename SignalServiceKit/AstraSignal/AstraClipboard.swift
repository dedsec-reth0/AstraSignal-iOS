//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

public import UIKit

/// AstraSignal P9: clipboard protection. Ported from AstraGram's `AstraSecurity.pasteboardChanged`.
///
/// The decision is here so it can be tested; the app target watches the pasteboard (`AstraClipboardObserver`).
/// Rules: docs/features/P9-clipboard-protection.md.
public enum AstraClipboard {

    /// How long what the app copies stays on the clipboard with "expire" on (AstraGram: one minute).
    public static let expiration: TimeInterval = 60

    /// The options to re-set the pasteboard's items with, or nil when neither setting is on.
    public static func pasteboardOptions(
        expire: Bool,
        localOnly: Bool,
        now: Date,
    ) -> [UIPasteboard.OptionsKey: Any]? {
        guard expire || localOnly else {
            return nil
        }
        var options: [UIPasteboard.OptionsKey: Any] = [:]
        if expire {
            options[.expirationDate] = now.addingTimeInterval(expiration)
        }
        if localOnly {
            options[.localOnly] = true
        }
        return options
    }
}
