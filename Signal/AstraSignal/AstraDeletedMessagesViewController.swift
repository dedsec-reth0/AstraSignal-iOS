//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import LibSignalClient
import SignalServiceKit
import SignalUI

/// AstraSignal D1: the log of messages other people deleted for everyone, newest first.
final class AstraDeletedMessagesViewController: OWSTableViewController2 {

    private struct Row {
        let chat: String
        let author: String
        let deletedBy: String
        let adminDelete: Bool
        let sentAt: String
        let deletedAt: String
        let body: String?
        let hasAttachments: Bool
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = OWSLocalizedString("ASTRA_DELETED_LOG_TITLE", comment: "AstraSignal: title of the log of messages other people deleted.")
        updateTableContents()
    }

    private func loadRows() -> [Row] {
        SSKEnvironment.shared.databaseStorageRef.read { tx in
            let contactManager = SSKEnvironment.shared.contactManagerRef
            func name(_ aciString: String?) -> String {
                guard let aciString, let aci = Aci.parseFrom(aciString: aciString) else {
                    return ""
                }
                return contactManager.displayName(for: SignalServiceAddress(aci), tx: tx).resolvedValue()
            }
            return AstraDeletedMessages.allEntries(tx: tx).map { entry in
                let chat = TSThread.fetchViaCache(uniqueId: entry.threadUniqueId, transaction: tx).map {
                    SSKEnvironment.shared.contactManagerImplRef.displayName(for: $0, transaction: tx)
                } ?? ""
                return Row(
                    chat: chat,
                    author: name(entry.authorAciString),
                    deletedBy: name(entry.deletedByAciString),
                    adminDelete: entry.adminDelete,
                    sentAt: DateUtil.formatTimestampRelatively(entry.sentTimestamp),
                    deletedAt: DateUtil.formatTimestampRelatively(entry.deletedAt),
                    body: entry.body,
                    hasAttachments: entry.hasAttachments,
                )
            }
        }
    }

    private func updateTableContents() {
        let rows = loadRows()
        let contents = OWSTableContents()
        let section = OWSTableSection()

        if rows.isEmpty {
            section.add(.softCenterLabel(withText: OWSLocalizedString(
                "ASTRA_DELETED_LOG_EMPTY",
                comment: "AstraSignal: shown when the deleted-messages log is empty.",
            )))
            navigationItem.rightBarButtonItem = nil
        } else {
            for row in rows {
                section.add(OWSTableItem(customCellBlock: {
                    let cell = OWSTableItem.newCell()
                    let stack = UIStackView()
                    stack.axis = .vertical
                    stack.spacing = 2

                    func label(_ text: String, _ font: UIFont, _ color: UIColor) -> UILabel {
                        let label = UILabel()
                        label.text = text
                        label.font = font
                        label.textColor = color
                        label.numberOfLines = 0
                        return label
                    }

                    stack.addArrangedSubview(label(row.chat, .dynamicTypeHeadline, .Signal.label))
                    stack.addArrangedSubview(label("\(row.author) · \(row.sentAt)", .dynamicTypeFootnote, .Signal.secondaryLabel))
                    let body = row.body?.nilIfEmpty ?? OWSLocalizedString("ASTRA_DELETED_LOG_NO_TEXT", comment: "AstraSignal: the deleted message had no text.")
                    stack.addArrangedSubview(label(body, .dynamicTypeBody, .Signal.label))
                    if row.hasAttachments {
                        stack.addArrangedSubview(label(OWSLocalizedString("ASTRA_DELETED_LOG_HAS_ATTACHMENTS", comment: "AstraSignal: the deleted message had attachments."), .dynamicTypeFootnote, .Signal.secondaryLabel))
                    }
                    let deletedText = row.adminDelete
                        ? String(format: OWSLocalizedString("ASTRA_DELETED_LOG_DELETED_BY_ADMIN_FORMAT", comment: "AstraSignal: deleted by a group admin. Embeds {{ admin name }} and {{ time }}."), row.deletedBy, row.deletedAt)
                        : String(format: OWSLocalizedString("ASTRA_DELETED_LOG_DELETED_FORMAT", comment: "AstraSignal: when the message was deleted. Embeds {{ time }}."), row.deletedAt)
                    stack.addArrangedSubview(label(deletedText, .dynamicTypeFootnote, .Signal.secondaryLabel))

                    cell.contentView.addSubview(stack)
                    stack.autoPinEdgesToSuperviewMargins()
                    cell.selectionStyle = .none
                    return cell
                }))
            }
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                title: OWSLocalizedString("ASTRA_DELETED_LOG_CLEAR", comment: "AstraSignal: button that empties the deleted-messages log."),
                style: .plain,
                target: self,
                action: #selector(didTapClear),
            )
        }

        contents.add(section)
        self.contents = contents
    }

    @objc
    private func didTapClear() {
        SSKEnvironment.shared.databaseStorageRef.write { tx in
            AstraDeletedMessages.clearLog(tx: tx)
        }
        updateTableContents()
    }
}
