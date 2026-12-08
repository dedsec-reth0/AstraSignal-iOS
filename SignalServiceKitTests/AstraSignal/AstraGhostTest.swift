//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import LibSignalClient
import Testing
@testable import SignalServiceKit

/// Ghost Mode (G2, G3, G6, G7, G8). Rules in docs/features/G-ghost-mode.md.
struct AstraGhostTest {

    private let aci = Aci.constantForTesting("00000000-0000-4000-8000-000000000001")

    private func receipt(_ thread: String, _ message: String, _ timestamp: UInt64) -> AstraGhost.HeldReceipt {
        AstraGhost.HeldReceipt(threadUniqueId: thread, authorAciString: aci.serviceIdString, timestamp: timestamp, messageUniqueId: message)
    }

    @Test
    func onlyReadAfterReplyIsOnByDefault() {
        let db = InMemoryDB()
        for setting in AstraSettingsStore.Ghost.allCases {
            let isOn = db.read { AstraSettingsStore.isGhostEnabled(setting, tx: $0) }
            #expect(isOn == (setting == .readAfterReply), "\(setting)")
        }
    }

    @Test
    func replyingTakesOnlyThatChatsReceiptsInOrder() {
        let db = InMemoryDB()
        db.write { tx in
            AstraGhost.hold(receipt("A", "m2", 20), tx: tx)
            AstraGhost.hold(receipt("B", "m3", 30), tx: tx)
            AstraGhost.hold(receipt("A", "m1", 10), tx: tx)
        }
        let taken = db.write { AstraGhost.takeHeldReceipts(threadUniqueId: "A", tx: $0) }
        #expect(taken.map(\.messageUniqueId) == ["m1", "m2"])
        #expect(taken.first?.authorAci == aci)
        #expect(db.read { AstraGhost.heldReceiptCount(tx: $0) } == 1)
        #expect(db.write { AstraGhost.takeHeldReceipts(threadUniqueId: "A", tx: $0) }.isEmpty)
    }

    @Test
    func holdingTheSameMessageTwiceKeepsOneReceipt() {
        let db = InMemoryDB()
        db.write { tx in
            AstraGhost.hold(receipt("A", "m1", 10), tx: tx)
            AstraGhost.hold(receipt("A", "m1", 10), tx: tx)
        }
        #expect(db.read { AstraGhost.heldReceiptCount(tx: $0) } == 1)
    }
}
