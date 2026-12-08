//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// AstraSignal design settings that colors read on every draw, so they are kept in memory as well as in the encrypted
/// database (AstraSettingsStore). Rules: docs/features/V-design.md.
public enum AstraAppearance {

    private static let monochromeFlag = AtomicBool(false, lock: .sharedGlobal)

    /// V1 "Monochrome": black, white and grays instead of Signal's blue (AstraGram's monochrome).
    public static var isMonochrome: Bool { monochromeFlag.get() }

    /// Reads the settings from the database. Returns true when something changed, so the UI can be refreshed.
    @discardableResult
    public static func reload(tx: DBReadTransaction) -> Bool {
        var isMonochrome = AstraSettingsStore.isMonochromeEnabled(tx: tx)
        #if DEBUG
        // Debug builds only: lets the look be checked on screens reachable without an account.
        if ProcessInfo.processInfo.arguments.contains("--astra-monochrome") || UserDefaults.standard.bool(forKey: "AstraDebugMonochrome") {
            isMonochrome = true
        }
        #endif
        let changed = isMonochrome != monochromeFlag.get()
        monochromeFlag.set(isMonochrome)
        return changed
    }

    public static func setMonochrome(_ isMonochrome: Bool, tx: DBWriteTransaction) {
        AstraSettingsStore.setMonochromeEnabled(isMonochrome, tx: tx)
        monochromeFlag.set(isMonochrome)
    }
}
