//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Testing
@testable import SignalServiceKit

/// P8. The vectors are the shared ones in docs/features/P8-strip-link-trackers.md; Android tests the same list.
struct AstraLinkTrackersTest {

    static let vectors: [(input: String, expected: String)] = [
        ("https://example.com/a?utm_source=x&id=5", "https://example.com/a?id=5"),
        ("https://example.com/?fbclid=abc", "https://example.com/"),
        ("https://example.com/p?a=1&gclid=2&b=3#frag", "https://example.com/p?a=1&b=3#frag"),
        ("https://example.com/p?UTM_Medium=x", "https://example.com/p"),
        ("https://www.youtube.com/watch?v=abc&si=XYZ", "https://www.youtube.com/watch?v=abc"),
        ("https://example.com/?si=keep", "https://example.com/?si=keep"),
        ("https://open.spotify.com/track/1?si=abc", "https://open.spotify.com/track/1"),
        ("https://example.com/?id=1", "https://example.com/?id=1"),
        ("mailto:a@b.c?utm_source=x", "mailto:a@b.c?utm_source=x"),
        ("https://example.com/?q=a%20b&utm_campaign=c", "https://example.com/?q=a%20b"),
        ("https://user@youtu.be:443/x?si=1", "https://user@youtu.be:443/x"),
        ("https://notyoutube.com/?si=1", "https://notyoutube.com/?si=1"),
        ("HTTPS://Example.com/?srsltid=1&x=2", "HTTPS://Example.com/?x=2"),
        ("https://example.com/?utm%5Fsource=x", "https://example.com/"),
        ("https://example.com/a?b=1&&utm_term=2", "https://example.com/a?b=1"),
        ("https://example.com/a#x?utm_source=1", "https://example.com/a#x?utm_source=1"),
    ]

    @Test(arguments: vectors)
    func sharedVector(input: String, expected: String) {
        #expect(AstraLinkTrackers.removingTrackers(from: input) == expected)
    }

    @Test
    func everyListedTrackerIsRemoved() {
        for name in AstraLinkTrackers.trackerNames {
            #expect(AstraLinkTrackers.removingTrackers(from: "https://example.com/?\(name)=1&keep=2") == "https://example.com/?keep=2")
        }
        #expect(AstraLinkTrackers.trackerNames.count == 27)
    }

    @Test
    func urlOverloadKeepsTheSameUrlWhenNothingChanges() {
        let url = URL(string: "https://example.com/?id=1")!
        #expect(AstraLinkTrackers.removingTrackers(from: url) == url)
        let tracked = URL(string: "https://example.com/?id=1&utm_source=x")!
        #expect(AstraLinkTrackers.removingTrackers(from: tracked) == URL(string: "https://example.com/?id=1")!)
    }

    @Test
    func settingIsOnByDefaultAndCanBeTurnedOff() {
        let db = InMemoryDB()
        #expect(db.read { tx in AstraSettingsStore.isStripLinkTrackersEnabled(tx: tx) })
        db.write { tx in AstraSettingsStore.setStripLinkTrackersEnabled(false, tx: tx) }
        #expect(!db.read { tx in AstraSettingsStore.isStripLinkTrackersEnabled(tx: tx) })
        db.write { tx in AstraSettingsStore.setStripLinkTrackersEnabled(true, tx: tx) }
        #expect(db.read { tx in AstraSettingsStore.isStripLinkTrackersEnabled(tx: tx) })
    }
}
