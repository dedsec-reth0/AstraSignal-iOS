//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import LibSignalClient
import Testing
@testable import SignalServiceKit

/// D1/D2. Rules in docs/features/D-deleted-messages.md.
struct AstraDeletedMessagesTest {

    private let me = Aci.constantForTesting("00000000-0000-4000-8000-000000000001")
    private let other = Aci.constantForTesting("00000000-0000-4000-8000-000000000002")

    @Test
    func aDeleteBySomeoneElseIsKeptWhenOn() {
        #expect(AstraDeletedMessages.shouldKeep(isEnabled: true, deleteAuthorAci: other, localAci: me))
    }

    @Test
    func nothingIsKeptWhenOff() {
        #expect(!AstraDeletedMessages.shouldKeep(isEnabled: false, deleteAuthorAci: other, localAci: me))
    }

    @Test
    func theUsersOwnDeleteIsAlwaysApplied() {
        #expect(!AstraDeletedMessages.shouldKeep(isEnabled: true, deleteAuthorAci: me, localAci: me))
    }

    @Test
    func settingIsOffByDefault() {
        let db = InMemoryDB()
        #expect(!db.read { AstraSettingsStore.isKeepDeletedMessagesEnabled(tx: $0) })
    }

    @Test
    func logIsNewestFirstAndCanBeCleared() {
        let db = InMemoryDB()
        func entry(_ id: String, deletedAt: UInt64) -> AstraDeletedMessages.Entry {
            AstraDeletedMessages.Entry(messageUniqueId: id, threadUniqueId: "T", authorAciString: other.serviceIdString, deletedByAciString: other.serviceIdString, adminDelete: false, sentTimestamp: 1, deletedAt: deletedAt, body: "hi", hasAttachments: false)
        }
        db.write { tx in
            AstraDeletedMessages.store.writeValueAsJSON(entry("old", deletedAt: 10), forKey: "old", tx: tx)
            AstraDeletedMessages.store.writeValueAsJSON(entry("new", deletedAt: 20), forKey: "new", tx: tx)
        }
        #expect(db.read { AstraDeletedMessages.allEntries(tx: $0) }.map(\.messageUniqueId) == ["new", "old"])
        #expect(db.read { AstraDeletedMessages.isKept(messageUniqueId: "old", tx: $0) })
        db.write { AstraDeletedMessages.clearLog(tx: $0) }
        #expect(db.read { AstraDeletedMessages.allEntries(tx: $0) }.isEmpty)
        #expect(!db.read { AstraDeletedMessages.isKept(messageUniqueId: "old", tx: $0) })
    }
}
