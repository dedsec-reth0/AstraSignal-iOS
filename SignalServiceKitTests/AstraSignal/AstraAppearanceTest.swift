//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Testing
@testable import SignalServiceKit

/// V1 Monochrome. Rules in docs/features/V-design.md.
@Suite(.serialized)
struct AstraAppearanceTest {

    @Test
    func monochromeIsOffByDefaultAndReloadReportsChanges() {
        let db = InMemoryDB()
        #expect(!db.read { AstraSettingsStore.isMonochromeEnabled(tx: $0) })
        _ = db.read { AstraAppearance.reload(tx: $0) }
        #expect(!AstraAppearance.isMonochrome)

        db.write { AstraAppearance.setMonochrome(true, tx: $0) }
        #expect(AstraAppearance.isMonochrome)
        #expect(db.read { AstraSettingsStore.isMonochromeEnabled(tx: $0) })
        #expect(db.read { AstraAppearance.reload(tx: $0) } == false)

        db.write { AstraSettingsStore.setMonochromeEnabled(false, tx: $0) }
        #expect(db.read { AstraAppearance.reload(tx: $0) } == true)
        #expect(!AstraAppearance.isMonochrome)
    }
}
