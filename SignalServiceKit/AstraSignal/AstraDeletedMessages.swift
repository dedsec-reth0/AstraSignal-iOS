//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
public import LibSignalClient

/// AstraSignal "Deleted messages" (D1, D2): a message someone else deleted for everyone stays in the chat, marked as
/// deleted, and a copy goes into a log. Ported from AstraGram's AstraAntiDelete / AstraMessageStore.
///
/// Only deletes sent by *another* person (the author, or a group admin) are kept: TSMessage.remotelyDeleteMessage
/// applies the user's own deletes (on this device or synced from a linked device) before it gets here, and "delete for
/// me" never goes through it. Stories are deleted elsewhere and are not kept. Disappearing-message timers and view-once
/// are not touched by this feature.
///
/// Stored in Signal's encrypted database (GRDB over SQLCipher), in a collection of its own.
/// Rules: docs/features/D-deleted-messages.md.
public enum AstraDeletedMessages {

    public struct Entry: Codable, Equatable {
        public let messageUniqueId: String
        public let threadUniqueId: String
        public let authorAciString: String?
        public let deletedByAciString: String
        public let adminDelete: Bool
        public let sentTimestamp: UInt64
        public let deletedAt: UInt64
        public let body: String?
        public let hasAttachments: Bool
    }

    static let store = NewKeyValueStore(collection: "AstraDeletedMessages")

    /// Whether a delete for everyone should be kept instead of applied. Pure, so it can be tested.
    public static func shouldKeep(isEnabled: Bool, deleteAuthorAci: Aci, localAci: Aci) -> Bool {
        return isEnabled && deleteAuthorAci != localAci
    }

    /// Logs the message instead of deleting it. The message itself is not changed; it is touched so the chat redraws
    /// it with its "deleted" mark.
    static func keep(_ message: TSMessage, deleteAuthorAci: Aci, serverTimestamp: UInt64, tx: DBWriteTransaction) {
        let authorAci = (message as? TSIncomingMessage)?.authorAddress.aci
            ?? DependenciesBridge.shared.tsAccountManager.localIdentifiers(tx: tx)?.aci
        let entry = Entry(
            messageUniqueId: message.uniqueId,
            threadUniqueId: message.uniqueThreadId,
            authorAciString: authorAci?.serviceIdString,
            deletedByAciString: deleteAuthorAci.serviceIdString,
            adminDelete: authorAci != deleteAuthorAci,
            sentTimestamp: message.timestamp,
            deletedAt: serverTimestamp,
            body: message.body,
            hasAttachments: message.hasBodyAttachments(transaction: tx),
        )
        store.writeValueAsJSON(entry, forKey: message.uniqueId, tx: tx)
        SSKEnvironment.shared.databaseStorageRef.touch(interaction: message, shouldReindex: false, tx: tx)
        Logger.info("Kept a message deleted by someone else (admin: \(entry.adminDelete))")
    }

    /// For the chat's "deleted" mark.
    public static func isKept(messageUniqueId: String, tx: DBReadTransaction) -> Bool {
        return store.fetchValue(Data.self, forKey: messageUniqueId, tx: tx) != nil
    }

    /// The log, newest first.
    public static func allEntries(tx: DBReadTransaction) -> [Entry] {
        return store.fetchKeys(tx: tx)
            .compactMap { try? store.fetchJSONAsValue(Entry.self, forKey: $0, tx: tx) }
            .sorted { $0.deletedAt > $1.deletedAt }
    }

    /// Clears the log. Kept messages stay in their chats, without the "deleted" mark.
    public static func clearLog(tx: DBWriteTransaction) {
        store.removeAll(tx: tx)
    }
}
