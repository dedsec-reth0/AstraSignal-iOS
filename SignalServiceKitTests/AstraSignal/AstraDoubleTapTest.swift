//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Testing
@testable import SignalServiceKit

/// O6. The decision table is the shared one in docs/features/O6-double-tap-action.md; Android tests the same table.
struct AstraDoubleTapTest {

    private typealias Resolved = AstraDoubleTapAction.Resolved

    /// Everything allowed / nothing allowed.
    private func all(_ action: AstraDoubleTapAction) -> Resolved? {
        action.resolve(canEdit: true, canReply: true, canCopy: true, canForward: true)
    }

    private func nothing(_ action: AstraDoubleTapAction) -> Resolved? {
        action.resolve(canEdit: false, canReply: false, canCopy: false, canForward: false)
    }

    @Test
    func eachActionWhenTheMenuAllowsEverything() {
        #expect(all(.signalDefault) == .edit)
        #expect(all(.reply) == .reply)
        #expect(all(.copy) == .copy)
        #expect(all(.forward) == .forward)
        #expect(all(.editOrReply) == .edit)
        #expect(all(.none) == nil)
    }

    @Test
    func nothingHappensWhenTheMenuAllowsNothing() {
        for action in AstraDoubleTapAction.allCases {
            #expect(nothing(action) == nil)
        }
    }

    @Test
    func editOrReplyRepliesToMessagesThatCannotBeEdited() {
        #expect(AstraDoubleTapAction.editOrReply.resolve(canEdit: false, canReply: true, canCopy: true, canForward: true) == .reply)
        #expect(AstraDoubleTapAction.editOrReply.resolve(canEdit: false, canReply: false, canCopy: true, canForward: true) == nil)
    }

    @Test
    func signalDefaultOnlyEdits() {
        #expect(AstraDoubleTapAction.signalDefault.resolve(canEdit: false, canReply: true, canCopy: true, canForward: true) == nil)
    }

    @Test
    func storedValuesAreTheSharedKeys() {
        #expect(AstraDoubleTapAction.allCases.map(\.rawValue) == ["signal_default", "reply", "copy", "forward", "edit_or_reply", "none"])
    }

    @Test
    func settingDefaultsToSignalsBehaviourAndPersists() {
        let db = InMemoryDB()
        #expect(db.read { AstraSettingsStore.doubleTapAction(tx: $0) } == .signalDefault)
        db.write { AstraSettingsStore.setDoubleTapAction(.reply, tx: $0) }
        #expect(db.read { AstraSettingsStore.doubleTapAction(tx: $0) } == .reply)
    }
}
