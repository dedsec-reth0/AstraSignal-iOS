//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// AstraSignal O6: what a double tap on a message does.
///
/// Ported from AstraGram's `doubleTapAction` (`AstraDoubleTap.swift`), adapted to Signal: Signal's own double tap
/// edits your own message, so that stays the default. An action is only taken when the message's long-press menu
/// would offer it, so a double tap can never do what the menu does not allow. Rules and the shared decision table:
/// docs/features/O6-double-tap-action.md; Android follows the same document.
public enum AstraDoubleTapAction: String, CaseIterable {
    /// Signal's behaviour: edit your own message (nothing on others).
    case signalDefault = "signal_default"
    case reply
    case copy
    case forward
    /// Edit your own message; reply to anyone else's.
    case editOrReply = "edit_or_reply"
    /// A double tap does nothing.
    case none

    public enum Resolved: Equatable {
        case edit
        case reply
        case copy
        case forward
    }

    /// What to do for a message, given what its long-press menu allows; nil when the double tap is not handled.
    public func resolve(canEdit: Bool, canReply: Bool, canCopy: Bool, canForward: Bool) -> Resolved? {
        switch self {
        case .signalDefault:
            return canEdit ? .edit : nil
        case .reply:
            return canReply ? .reply : nil
        case .copy:
            return canCopy ? .copy : nil
        case .forward:
            return canForward ? .forward : nil
        case .editOrReply:
            if canEdit {
                return .edit
            }
            return canReply ? .reply : nil
        case .none:
            return nil
        }
    }
}
