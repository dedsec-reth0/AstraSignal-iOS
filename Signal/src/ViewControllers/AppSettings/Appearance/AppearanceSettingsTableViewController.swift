//
// Copyright 2019 Signal Messenger, LLC
// SPDX-License-Identifier: AGPL-3.0-only
//

import SignalServiceKit
import SignalUI

final class AppearanceSettingsTableViewController: OWSTableViewController2 {
    override func viewDidLoad() {
        super.viewDidLoad()

        title = OWSLocalizedString("SETTINGS_APPEARANCE_TITLE", comment: "The title for the appearance settings.")

        updateTableContents()
    }

    override func themeDidChange() {
        super.themeDidChange()

        updateTableContents()
    }

    private func updateTableContents() {
        let contents = OWSTableContents()

        let firstSection = OWSTableSection()
        firstSection.add(OWSTableItem.disclosureItem(
            withText: OWSLocalizedString(
                "SETTINGS_APPEARANCE_THEME_TITLE",
                comment: "The title for the theme section in the appearance settings.",
            ),
            accessoryText: ThemeSettingsTableViewController.currentThemeName,
        ) { [weak self] in
            guard let self else { return }
            let vc = ThemeSettingsTableViewController()
            self.navigationController?.pushViewController(vc, animated: true)
        })
        firstSection.add(OWSTableItem.disclosureItem(
            withText: OWSLocalizedString(
                "SETTINGS_ITEM_COLOR_AND_WALLPAPER",
                comment: "Label for settings view that allows user to change the chat color and wallpaper.",
            ),
        ) { [weak self] in
            guard let self else { return }
            let vc = ColorAndWallpaperSettingsViewController()
            self.navigationController?.pushViewController(vc, animated: true)
        })
        firstSection.add(
            OWSTableItem(
                customCellBlock: { [weak self] in
                    OWSTableItem.buildCell(
                        itemName: OWSLocalizedString(
                            "SETTINGS_APPEARANCE_APP_ICON",
                            comment: "The title for the app icon section in the appearance settings.",
                        ),
                        accessoryType: .disclosureIndicator,
                        accessoryContentView: self?.buildCurrentAppIconView(),
                    )
                },
                actionBlock: { [weak self] in
                    guard let self else { return }
                    let vc = AppIconSettingsTableViewController()
                    vc.iconDelegate = self
                    self.navigationController?.pushViewController(vc, animated: true)
                },
            ),
        )

        contents.add(firstSection)

        // AstraSignal design (section V in docs/ASTRASIGNAL_FEATURE_CHECKLIST.md).
        let astraSection = OWSTableSection()
        astraSection.headerTitle = OWSLocalizedString("ASTRA_SETTINGS_SECTION_TITLE", comment: "Header for AstraSignal's own section in the privacy settings.")
        astraSection.footerTitle = OWSLocalizedString("ASTRA_MONOCHROME_FOOTER", comment: "AstraSignal: footer explaining the Monochrome look.")
        astraSection.add(.switch(
            withText: OWSLocalizedString("ASTRA_MONOCHROME", comment: "AstraSignal: switch for the Monochrome look (black, white and grays)."),
            isOn: { AstraAppearance.isMonochrome },
            actionBlock: { [weak self] uiSwitch in
                let isOn = uiSwitch.isOn
                SSKEnvironment.shared.databaseStorageRef.write { AstraAppearance.setMonochrome(isOn, tx: $0) }
                Theme.setupAppearance()
                NotificationCenter.default.post(name: .themeDidChange, object: nil)
                self?.updateTableContents()
            },
        ))
        contents.add(astraSection)

        // TODO iOS 13 – maybe expose the preferred language settings here to match android
        // It not longer seems to exist in iOS 13.1 so not sure if Apple got rid of it
        // or it has just temporarily been disabled.

        self.contents = contents
    }

    private func buildCurrentAppIconView() -> UIView {
        let image = UIImage(resource: UIApplication.shared.currentAppIcon.previewImageResource)
        let imageView = UIImageView(image: image)
        imageView.autoSetDimensions(to: .square(24))
        // 60x60 icons have corner radius 12
        // 12 * (24/60) = 4.8
        imageView.layer.cornerRadius = 4.8
        imageView.clipsToBounds = true
        return imageView
    }
}

extension AppearanceSettingsTableViewController: AppIconSettingsTableViewControllerDelegate {
    func didChangeIcon() {
        updateTableContents()
    }
}
