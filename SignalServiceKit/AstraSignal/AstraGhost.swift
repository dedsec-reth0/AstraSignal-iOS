//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
public import LibSignalClient

/// AstraSignal Ghost Mode (G2, G3, G6, G7, G8): hides this device's activity while the user still sees everyone else's.
///
/// Ported from AstraGram's AstraGhostMode. In Signal, turning read receipts or typing indicators off also hides other
/// people's (OWSReceiptManager.processReadReceipts, TypingIndicatorsImpl.typingAddress). Ghost Mode does not touch that:
/// Signal's own switches stay on, and these settings only stop what this device sends, where it is sent:
/// - read receipts (G2): OWSReceiptManager.messageWasRead holds them here instead;
/// - voice messages played / view-once opened (G8): OWSReceiptManager.messageWasViewed;
/// - story views (G6): OWSReceiptManager.storyWasViewed;
/// - typing (G7): TypingIndicatorsImpl.OutgoingIndicators.sendTypingMessageIfNecessary.
/// Held read receipts are sent for a chat when the user replies there (G3). Rules: docs/features/G-ghost-mode.md.
public enum AstraGhost {

    /// A read receipt Ghost Mode held back.
    public struct HeldReceipt: Codable, Equatable {
        public let threadUniqueId: String
        public let authorAciString: String
        public let timestamp: UInt64
        public let messageUniqueId: String

        public var authorAci: Aci? { Aci.parseFrom(aciString: authorAciString) }
    }

    /// Kept in the encrypted database, one entry per message (keyed by its unique id).
    static let heldReceiptsStore = NewKeyValueStore(collection: "AstraGhostHeldReadReceipts")

    public static func hold(_ receipt: HeldReceipt, tx: DBWriteTransaction) {
        heldReceiptsStore.writeValueAsJSON(receipt, forKey: receipt.messageUniqueId, tx: tx)
    }

    /// The receipts held for a chat, removed from the store.
    public static func takeHeldReceipts(threadUniqueId: String, tx: DBWriteTransaction) -> [HeldReceipt] {
        var taken: [HeldReceipt] = []
        for key in heldReceiptsStore.fetchKeys(tx: tx) {
            guard let receipt = try? heldReceiptsStore.fetchJSONAsValue(HeldReceipt.self, forKey: key, tx: tx) else {
                continue
            }
            if receipt.threadUniqueId == threadUniqueId {
                taken.append(receipt)
                heldReceiptsStore.removeValue(forKey: key, tx: tx)
            }
        }
        return taken.sorted { $0.timestamp < $1.timestamp }
    }

    public static func heldReceiptCount(tx: DBReadTransaction) -> Int {
        heldReceiptsStore.fetchKeys(tx: tx).count
    }
}
