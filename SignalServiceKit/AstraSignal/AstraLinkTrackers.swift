//
// Copyright 2026 AstraSignal
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// AstraSignal P8: removes query parameters that only track where a click came from.
///
/// Ported from AstraGram's `AstraLinkSafety.removingTrackers`. The rules and the shared test vectors are in
/// `docs/features/P8-strip-link-trackers.md`; the Android implementation follows the same document.
///
/// Only http(s) links change. Everything except the removed parameters is kept exactly as written, and a link
/// with nothing to remove is returned unchanged.
public enum AstraLinkTrackers {

    /// Parameter names (lowercased) that are removed on any host. Names starting with `utm_` are removed too.
    static let trackerNames: Set<String> = [
        "fbclid", "gclid", "gclsrc", "dclid", "gbraid", "wbraid", "msclkid", "yclid", "ysclid", "twclid", "ttclid",
        "igshid", "igsh", "mc_cid", "mc_eid", "_hsenc", "_hsmi", "mkt_tok", "vero_id", "oly_anon_id", "oly_enc_id",
        "s_cid", "li_fat_id", "_openstat", "rb_clickid", "wickedid", "srsltid",
    ]

    /// Hosts (and their subdomains) where `si` is a share identifier. Elsewhere `si` is an ordinary parameter.
    static let shareIdHosts: [String] = ["youtube.com", "youtu.be", "spotify.com"]

    /// The link to open: without trackers when the setting is on, otherwise unchanged.
    public static func urlForOpening(_ url: URL) -> URL {
        let isEnabled = SSKEnvironment.shared.databaseStorageRef.read { tx in
            AstraSettingsStore.isStripLinkTrackersEnabled(tx: tx)
        }
        return isEnabled ? removingTrackers(from: url) : url
    }

    public static func removingTrackers(from url: URL) -> URL {
        let original = url.absoluteString
        let cleaned = removingTrackers(from: original)
        if cleaned == original {
            return url
        }
        return URL(string: cleaned) ?? url
    }

    public static func removingTrackers(from link: String) -> String {
        let lowercased = link.lowercased()
        guard lowercased.hasPrefix("http://") || lowercased.hasPrefix("https://") else {
            return link
        }

        // The fragment is never changed; a "?" inside it does not start a query.
        let base: Substring
        let fragment: Substring?
        if let hashIndex = link.firstIndex(of: "#") {
            base = link[..<hashIndex]
            fragment = link[link.index(after: hashIndex)...]
        } else {
            base = link[...]
            fragment = nil
        }

        guard let questionIndex = base.firstIndex(of: "?") else {
            return link
        }
        let beforeQuery = base[..<questionIndex]
        let query = base[base.index(after: questionIndex)...]

        let isShareIdHost = Self.isShareIdHost(host(of: beforeQuery))

        var kept: [Substring] = []
        var removedAny = false
        for item in query.split(separator: "&", omittingEmptySubsequences: false) {
            if item.isEmpty {
                continue
            }
            let rawName = item.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).first ?? item
            let name = (String(rawName).removingPercentEncoding ?? String(rawName)).lowercased()
            if name.hasPrefix("utm_") || trackerNames.contains(name) || (name == "si" && isShareIdHost) {
                removedAny = true
            } else {
                kept.append(item)
            }
        }

        guard removedAny else {
            return link
        }

        var result = String(beforeQuery)
        if !kept.isEmpty {
            result += "?" + kept.joined(separator: "&")
        }
        if let fragment {
            result += "#" + fragment
        }
        return result
    }

    /// The lowercased host of `scheme://[userinfo@]host[:port][/path]`.
    private static func host(of beforeQuery: Substring) -> String {
        guard let schemeEnd = beforeQuery.range(of: "://") else {
            return ""
        }
        var authority = beforeQuery[schemeEnd.upperBound...]
        if let slashIndex = authority.firstIndex(of: "/") {
            authority = authority[..<slashIndex]
        }
        if let atIndex = authority.lastIndex(of: "@") {
            authority = authority[authority.index(after: atIndex)...]
        }
        if let colonIndex = authority.lastIndex(of: ":") {
            authority = authority[..<colonIndex]
        }
        return authority.lowercased()
    }

    private static func isShareIdHost(_ host: String) -> Bool {
        shareIdHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
