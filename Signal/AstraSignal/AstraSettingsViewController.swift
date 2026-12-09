//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import SignalServiceKit
import SignalUI

/// AstraSignal: every feature ported from AstraGram, in one screen (Settings → AstraSignal).
/// Feature IDs are those of docs/ASTRASIGNAL_FEATURE_CHECKLIST.md.
final class AstraSettingsViewController: OWSTableViewController2 {

    override func viewDidLoad() {
        super.viewDidLoad()
        title = OWSLocalizedString("ASTRA_SETTINGS_SECTION_TITLE", comment: "Header for AstraSignal's own section in the privacy settings.")
        updateTableContents()
    }

    private static var db: SDSDatabaseStorage { SSKEnvironment.shared.databaseStorageRef }

    private func updateTableContents() {
        let contents = OWSTableContents()
        contents.add(ghostSection())
        contents.add(deletedSection())
        contents.add(linksSection())
        contents.add(clipboardSection())
        contents.add(chatsSection())
        contents.add(appearanceSection())
        self.contents = contents
    }

    // MARK: - Ghost Mode (G2, G3, G6, G7, G8)

    private func ghostSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.headerTitle = OWSLocalizedString("ASTRA_GHOST_TITLE", comment: "AstraSignal: header of the Ghost Mode section in the privacy settings.")
        section.footerTitle = OWSLocalizedString("ASTRA_GHOST_FOOTER", comment: "AstraSignal: footer explaining Ghost Mode.")
        let isHidingReadReceipts = Self.db.read { AstraSettingsStore.isGhostEnabled(.hideReadReceipts, tx: $0) }
        for setting in AstraSettingsStore.Ghost.allCases {
            // "Mark as read when I reply" only matters while read receipts are hidden.
            if setting == .readAfterReply, !isHidingReadReceipts {
                continue
            }
            section.add(.switch(
                withText: Self.ghostTitle(setting),
                isOn: { Self.db.read { AstraSettingsStore.isGhostEnabled(setting, tx: $0) } },
                actionBlock: { [weak self] uiSwitch in
                    let isOn = uiSwitch.isOn
                    Self.db.write { AstraSettingsStore.setGhostEnabled(setting, isOn, tx: $0) }
                    if setting == .hideReadReceipts {
                        self?.updateTableContents()
                    }
                },
            ))
        }
        return section
    }

    private static func ghostTitle(_ setting: AstraSettingsStore.Ghost) -> String {
        switch setting {
        case .hideReadReceipts:
            return OWSLocalizedString("ASTRA_GHOST_READ_RECEIPTS", comment: "AstraSignal Ghost Mode switch: do not send read receipts.")
        case .readAfterReply:
            return OWSLocalizedString("ASTRA_GHOST_READ_AFTER_REPLY", comment: "AstraSignal Ghost Mode switch: send read receipts for a chat when replying in it.")
        case .hideViewedReceipts:
            return OWSLocalizedString("ASTRA_GHOST_VIEWED", comment: "AstraSignal Ghost Mode switch: do not report played voice messages and opened view-once media.")
        case .hideStoryViews:
            return OWSLocalizedString("ASTRA_GHOST_STORY_VIEWS", comment: "AstraSignal Ghost Mode switch: do not report story views.")
        case .hideTyping:
            return OWSLocalizedString("ASTRA_GHOST_TYPING", comment: "AstraSignal Ghost Mode switch: do not send typing indicators.")
        }
    }

    // MARK: - Deleted messages (D1, D2)

    private func deletedSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.headerTitle = OWSLocalizedString("ASTRA_DELETED_TITLE", comment: "AstraSignal: header of the deleted messages section in the privacy settings.")
        section.footerTitle = OWSLocalizedString("ASTRA_DELETED_FOOTER", comment: "AstraSignal: footer explaining 'keep deleted messages'.")
        section.add(.switch(
            withText: OWSLocalizedString("ASTRA_DELETED_KEEP", comment: "AstraSignal: switch that keeps messages other people delete for everyone."),
            isOn: { Self.db.read { AstraSettingsStore.isKeepDeletedMessagesEnabled(tx: $0) } },
            actionBlock: { uiSwitch in
                let isOn = uiSwitch.isOn
                Self.db.write { AstraSettingsStore.setKeepDeletedMessagesEnabled(isOn, tx: $0) }
            },
        ))
        section.add(.disclosureItem(
            withText: OWSLocalizedString("ASTRA_DELETED_LOG_TITLE", comment: "AstraSignal: title of the log of messages other people deleted."),
            actionBlock: { [weak self] in
                self?.navigationController?.pushViewController(AstraDeletedMessagesViewController(), animated: true)
            },
        ))
        return section
    }

    // MARK: - Privacy: links (P8)

    private func linksSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.headerTitle = OWSLocalizedString("SETTINGS_PRIVACY_TITLE", comment: "The title for the privacy settings.")
        section.footerTitle = OWSLocalizedString("ASTRA_SETTINGS_STRIP_LINK_TRACKERS_FOOTER", comment: "Footer explaining the AstraSignal 'remove trackers from links' setting.")
        section.add(.switch(
            withText: OWSLocalizedString("ASTRA_SETTINGS_STRIP_LINK_TRACKERS", comment: "Label for the AstraSignal setting that removes tracking parameters from links that are opened."),
            isOn: { Self.db.read { AstraSettingsStore.isStripLinkTrackersEnabled(tx: $0) } },
            actionBlock: { uiSwitch in
                let isOn = uiSwitch.isOn
                Self.db.write { AstraSettingsStore.setStripLinkTrackersEnabled(isOn, tx: $0) }
            },
        ))
        return section
    }

    // MARK: - Privacy: clipboard (P9)

    private func clipboardSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.footerTitle = OWSLocalizedString("ASTRA_SETTINGS_CLIPBOARD_FOOTER", comment: "Footer explaining the AstraSignal clipboard settings.")
        section.add(.switch(
            withText: OWSLocalizedString("ASTRA_SETTINGS_CLIPBOARD_EXPIRE", comment: "Label for the AstraSignal setting that removes what the app copies from the clipboard after a minute."),
            isOn: { Self.db.read { AstraSettingsStore.isClipboardExpireEnabled(tx: $0) } },
            actionBlock: { uiSwitch in
                let isOn = uiSwitch.isOn
                Self.db.write { AstraSettingsStore.setClipboardExpireEnabled(isOn, tx: $0) }
            },
        ))
        section.add(.switch(
            withText: OWSLocalizedString("ASTRA_SETTINGS_CLIPBOARD_LOCAL_ONLY", comment: "Label for the AstraSignal setting that keeps what the app copies off the user's other devices."),
            isOn: { Self.db.read { AstraSettingsStore.isClipboardLocalOnlyEnabled(tx: $0) } },
            actionBlock: { uiSwitch in
                let isOn = uiSwitch.isOn
                Self.db.write { AstraSettingsStore.setClipboardLocalOnlyEnabled(isOn, tx: $0) }
            },
        ))
        return section
    }

    // MARK: - Chats: double tap (O6)

    private func chatsSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.headerTitle = OWSLocalizedString("SETTINGS_CHATS", comment: "Title for the 'chats' link in settings.")
        section.add(.disclosureItem(
            withText: OWSLocalizedString("ASTRA_SETTINGS_DOUBLE_TAP", comment: "Label for the AstraSignal setting that chooses what a double tap on a message does."),
            accessoryText: Self.doubleTapTitle(Self.db.read { AstraSettingsStore.doubleTapAction(tx: $0) }),
            actionBlock: { [weak self] in
                self?.showDoubleTapPicker()
            },
        ))
        return section
    }

    private func showDoubleTapPicker() {
        let actionSheet = ActionSheetController(title: OWSLocalizedString(
            "ASTRA_SETTINGS_DOUBLE_TAP",
            comment: "Label for the AstraSignal setting that chooses what a double tap on a message does.",
        ))
        for action in AstraDoubleTapAction.allCases {
            actionSheet.addAction(.init(
                title: Self.doubleTapTitle(action),
                handler: { [weak self] _ in
                    Self.db.write { AstraSettingsStore.setDoubleTapAction(action, tx: $0) }
                    self?.updateTableContents()
                },
            ))
        }
        actionSheet.addAction(OWSActionSheets.cancelAction)
        presentActionSheet(actionSheet)
    }

    private static func doubleTapTitle(_ action: AstraDoubleTapAction) -> String {
        switch action {
        case .signalDefault:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_SIGNAL_DEFAULT", comment: "AstraSignal double tap choice: Signal's behaviour, edit your own message.")
        case .reply:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_REPLY", comment: "AstraSignal double tap choice: reply to the message.")
        case .copy:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_COPY", comment: "AstraSignal double tap choice: copy the message's text.")
        case .forward:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_FORWARD", comment: "AstraSignal double tap choice: forward the message.")
        case .editOrReply:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_EDIT_OR_REPLY", comment: "AstraSignal double tap choice: edit your own message, reply to others.")
        case .none:
            return OWSLocalizedString("ASTRA_DOUBLE_TAP_NONE", comment: "AstraSignal double tap choice: a double tap does nothing.")
        }
    }

    // MARK: - Appearance: Monochrome (V1)

    private func appearanceSection() -> OWSTableSection {
        let section = OWSTableSection()
        section.headerTitle = OWSLocalizedString("SETTINGS_APPEARANCE_TITLE", comment: "The title for the appearance settings.")
        section.footerTitle = OWSLocalizedString("ASTRA_MONOCHROME_FOOTER", comment: "AstraSignal: footer explaining the Monochrome look.")
        section.add(.switch(
            withText: OWSLocalizedString("ASTRA_MONOCHROME", comment: "AstraSignal: switch for the Monochrome look (black, white and grays)."),
            isOn: { AstraAppearance.isMonochrome },
            actionBlock: { [weak self] uiSwitch in
                let isOn = uiSwitch.isOn
                Self.db.write { AstraAppearance.setMonochrome(isOn, tx: $0) }
                Theme.setupAppearance()
                NotificationCenter.default.post(name: .themeDidChange, object: nil)
                self?.updateTableContents()
            },
        ))
        // AstraSignal icons: the app icon picker lists AstraSignal's own icons right after the default one.
        section.add(.disclosureItem(
            withText: OWSLocalizedString("SETTINGS_APP_ICON_TITLE", comment: "The title for the app icon selection settings page."),
            actionBlock: { [weak self] in
                self?.navigationController?.pushViewController(AppIconSettingsTableViewController(), animated: true)
            },
        ))
        return section
    }
}
