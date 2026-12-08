//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Testing
import UIKit
@testable import SignalServiceKit

/// P9. Rules in docs/features/P9-clipboard-protection.md.
struct AstraClipboardTest {

    private let now = Date(timeIntervalSince1970: 1_000_000)

    @Test
    func nothingToDoWhenBothSettingsAreOff() {
        #expect(AstraClipboard.pasteboardOptions(expire: false, localOnly: false, now: now) == nil)
    }

    @Test
    func expireSetsAnExpirationOneMinuteAhead() throws {
        let options = try #require(AstraClipboard.pasteboardOptions(expire: true, localOnly: false, now: now))
        #expect(options[.expirationDate] as? Date == now.addingTimeInterval(60))
        #expect(options[.localOnly] == nil)
    }

    @Test
    func localOnlyKeepsItemsOnThisDevice() throws {
        let options = try #require(AstraClipboard.pasteboardOptions(expire: false, localOnly: true, now: now))
        #expect(options[.localOnly] as? Bool == true)
        #expect(options[.expirationDate] == nil)
    }

    @Test
    func bothSettingsTogether() throws {
        let options = try #require(AstraClipboard.pasteboardOptions(expire: true, localOnly: true, now: now))
        #expect(options[.expirationDate] as? Date == now.addingTimeInterval(60))
        #expect(options[.localOnly] as? Bool == true)
    }

    @Test
    func settingsAreOffByDefaultAndPersist() {
        let db = InMemoryDB()
        #expect(!db.read { tx in AstraSettingsStore.isClipboardExpireEnabled(tx: tx) })
        #expect(!db.read { tx in AstraSettingsStore.isClipboardLocalOnlyEnabled(tx: tx) })
        db.write { tx in
            AstraSettingsStore.setClipboardExpireEnabled(true, tx: tx)
            AstraSettingsStore.setClipboardLocalOnlyEnabled(true, tx: tx)
        }
        #expect(db.read { tx in AstraSettingsStore.isClipboardExpireEnabled(tx: tx) })
        #expect(db.read { tx in AstraSettingsStore.isClipboardLocalOnlyEnabled(tx: tx) })
    }
}
