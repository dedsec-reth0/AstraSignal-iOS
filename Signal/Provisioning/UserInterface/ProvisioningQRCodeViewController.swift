//
// Copyright 2019 Signal Messenger, LLC
// SPDX-License-Identifier: AGPL-3.0-only
//

import SignalServiceKit
import SignalUI
import SwiftUI

class ProvisioningQRCodeViewController: ProvisioningBaseViewController, ProvisioningSocketManagerUIDelegate {
    private let provisioningQRCodeViewModel: RotatingQRCodeView.Model
    private let provisioningSocketManager: ProvisioningSocketManager

    /// AstraSignal: the linking URL currently shown, and whether "Show code on a computer" waits for a fresh one.
    private var astraCurrentURL: URL?
    private var astraShareWhenFresh = false
    private var astraBackgroundTask: UIBackgroundTaskIdentifier = .invalid

    init(
        provisioningController: ProvisioningController,
        provisioningSocketManager: ProvisioningSocketManager,
    ) {
        provisioningQRCodeViewModel = RotatingQRCodeView.Model(
            urlDisplayMode: .loading,
            onRefreshButtonPressed: { [weak provisioningSocketManager] in
                provisioningSocketManager?.reset()
            },
        )
        self.provisioningSocketManager = provisioningSocketManager

        super.init(provisioningController: provisioningController)

        provisioningSocketManager.delegate = self
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        navigationItem.hidesBackButton = true

        let qrCodeViewHostingContainer = HostingContainer(wrappedView: ProvisioningQRCodeView(
            model: provisioningQRCodeViewModel,
            onCancel: { [unowned self] in
                self.provisioningSocketManager.stop()
                self.provisioningController.cancelProvisioning(from: self)
            },
            onShowOnComputer: { [unowned self] in
                self.astraShowOnComputer()
            },
        ))

        // AstraSignal: when the official Signal app is on this same phone, the user leaves AstraSignal to scan the
        // code on another screen. Ask iOS for the usual short background time so the waiting linking connection
        // isn't dropped (and the code isn't replaced) while they do.
        NotificationCenter.default.addObserver(self, selector: #selector(astraDidEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(astraWillEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)

        addChild(qrCodeViewHostingContainer)
        view.addSubview(qrCodeViewHostingContainer.view)
        qrCodeViewHostingContainer.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            qrCodeViewHostingContainer.view.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            qrCodeViewHostingContainer.view.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            qrCodeViewHostingContainer.view.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            qrCodeViewHostingContainer.view.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
        ])
        qrCodeViewHostingContainer.didMove(toParent: self)

        provisioningQRCodeViewModel.updateURLDisplayMode(.loading)
        provisioningSocketManager.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        provisioningSocketManager.stop()
    }

    // MARK: -

    func reset() {
        provisioningSocketManager.stop()
        provisioningQRCodeViewModel.updateURLDisplayMode(.loading)
        provisioningSocketManager.start()
    }

    func provisioningSocketManager(_ provisioningSocketManager: ProvisioningSocketManager, didUpdateProvisioningURL url: URL) {
        provisioningQRCodeViewModel.updateURLDisplayMode(.loaded(url))
        astraCurrentURL = url
        if astraShareWhenFresh {
            astraShareWhenFresh = false
            astraPresentShareSheet(for: url)
        }
    }

    // MARK: - AstraSignal: show the code on another screen

    /// Opens a fresh code (Signal's server keeps each one for 90 s) and shares a link to a page that draws it as a
    /// QR code in the computer's browser. The code travels in the URL fragment, which browsers never send to the server.
    private func astraShowOnComputer() {
        astraShareWhenFresh = true
        provisioningQRCodeViewModel.updateURLDisplayMode(.loading)
        provisioningSocketManager.reset()
    }

    private func astraPresentShareSheet(for url: URL) {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        guard
            let encoded = url.absoluteString.addingPercentEncoding(withAllowedCharacters: allowed),
            let pageURL = URL(string: "https://dedsec-reth0.github.io/AstraSignal/link/#t=\(Int(Date().timeIntervalSince1970))&u=\(encoded)")
        else {
            owsFailDebug("Can't build the link page URL")
            return
        }
        let activity = UIActivityViewController(activityItems: [pageURL], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = view
        activity.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 120, width: 1, height: 1)
        present(activity, animated: true)
    }

    @objc
    private func astraDidEnterBackground() {
        guard astraBackgroundTask == .invalid else { return }
        astraBackgroundTask = UIApplication.shared.beginBackgroundTask(withName: "AstraSignal device linking") { [weak self] in
            self?.astraEndBackgroundTask()
        }
    }

    @objc
    private func astraWillEnterForeground() {
        astraEndBackgroundTask()
    }

    private func astraEndBackgroundTask() {
        guard astraBackgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(astraBackgroundTask)
        astraBackgroundTask = .invalid
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        if astraBackgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(astraBackgroundTask)
        }
    }

    func provisioningSocketManagerDidPauseQRRotation(_ provisioningSocketManager: ProvisioningSocketManager) {
        provisioningQRCodeViewModel.updateURLDisplayMode(.refreshButton)
    }
}

// MARK: -

private struct ProvisioningQRCodeView: View {
    @ObservedObject var model: RotatingQRCodeView.Model
    let onCancel: () -> Void
    /// AstraSignal: share the code to a computer when the official Signal app is on this same phone.
    let onShowOnComputer: () -> Void

    var body: some View {
        GeometryReader { overallGeometry in
            let contentWidth = min(overallGeometry.size.width - 48, 440)

            ScrollableContentPinnedFooterView(centersContentVertically: true) {
                VStack(alignment: .center, spacing: 0) {
                    titleLabel

                    Spacer()
                        .frame(height: 24)

                    qrCode(dimension: contentWidth)

                    Spacer()
                        .frame(height: 16)

                    showOnComputerButton

                    Spacer()
                        .frame(height: 24)

                    instructionSteps

                    Spacer()
                        .frame(height: 24)

                    helpLink

#if TESTABLE_BUILD
                    if let qrCodeUrl = model.qrCodeViewModel.qrCodeURL {
                        Spacer().frame(height: 24)

                        debugURLActions(qrCodeUrl: qrCodeUrl)
                    }
#endif
                }
                .frame(maxWidth: contentWidth)
            } pinnedFooter: {
                cancelButton
            }
        }
    }

    private var titleLabel: some View {
        Text(OWSLocalizedString(
            "SECONDARY_ONBOARDING_SCAN_CODE_TITLE",
            comment: "header text while displaying a QR code which, when scanned, will link this device.",
        ))
        .font(.title)
        .fontWeight(.semibold)
        .foregroundStyle(Color.Signal.label)
        .multilineTextAlignment(.center)
    }

    private func qrCode(dimension: CGFloat) -> some View {
        RotatingQRCodeView(model: self.model)
            .frame(width: dimension, height: dimension)
    }

    private var instructionSteps: some View {
        VStack(alignment: .leading, spacing: 24) {
            InstructionStep(
                icon: .devicePhone,
                text: OWSLocalizedString(
                    "SECONDARY_ONBOARDING_SCAN_CODE_STEP_OPEN_PRIMARY",
                    comment: "First bullet point on the QR code screen for linking a device",
                ),
            )
            InstructionStep(
                icon: .personCircle,
                text: OWSLocalizedString(
                    "SECONDARY_ONBOARDING_SCAN_CODE_STEP_OPEN_SETTINGS",
                    comment: "Second bullet point on the QR code screen for linking a device",
                ),
            )
            InstructionStep(
                icon: .devices,
                text: OWSLocalizedString(
                    "SECONDARY_ONBOARDING_SCAN_CODE_STEP_LINK_DEVICE",
                    comment: "Third bullet point on the QR code screen for linking a device",
                ),
            )
        }
    }

    @ViewBuilder
    private func debugURLActions(qrCodeUrl: URL) -> some View {
        Button(LocalizationNotNeeded("Debug only: Copy URL")) {
            UIPasteboard.general.url = qrCodeUrl
        }
    }

    private var helpLink: some View {
        Link(
            OWSLocalizedString(
                "SECONDARY_ONBOARDING_SCAN_CODE_HELP_TEXT",
                comment: "Link text for page with troubleshooting info shown on the QR scanning screen",
            ),
            destination: URL.Support.troubleshootingMultipleDevices,
        )
        .font(.subheadline.weight(.semibold))
    }

    private var showOnComputerButton: some View {
        Button(OWSLocalizedString(
            "ASTRA_LINK_SHOW_ON_COMPUTER",
            comment: "AstraSignal: button on the linking QR code screen that shares the code to a computer, for when the official Signal app is on this same phone.",
        ), action: onShowOnComputer)
            .font(.headline)
    }

    private var cancelButton: some View {
        Button(CommonStrings.cancelButton, action: onCancel)
            .buttonStyle(Registration.UI.MediumSecondaryButtonStyle())
            .padding(.bottom, NSDirectionalEdgeInsets.buttonContainerLayoutMargins.bottom)
    }
}

// MARK: -

private struct InstructionStep: View {
    let icon: ImageResource
    let text: String

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 24, height: 24)
            Text(text)
                .font(.headline.weight(.regular))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color.Signal.secondaryLabel)
    }
}

// MARK: - Previews

#if DEBUG
private struct PreviewView: View {
    let urlDisplayMode: RotatingQRCodeView.Model.URLDisplayMode

    var body: some View {
        ProvisioningQRCodeView(
            model: RotatingQRCodeView.Model(
                urlDisplayMode: urlDisplayMode,
                onRefreshButtonPressed: {},
            ),
            onCancel: {},
            onShowOnComputer: {},
        )
        .padding(.horizontal, 16)
    }
}

#Preview("Loaded") {
    PreviewView(urlDisplayMode: .loaded(URL(string: "https://signal.org")!))
}

#Preview("Loading") {
    PreviewView(urlDisplayMode: .loading)
}

#Preview("Refresh Button") {
    PreviewView(urlDisplayMode: .refreshButton)
}
#endif
