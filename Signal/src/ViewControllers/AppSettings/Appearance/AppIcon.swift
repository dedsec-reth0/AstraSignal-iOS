//
// Copyright 2024 Signal Messenger, LLC
// SPDX-License-Identifier: AGPL-3.0-only
//

import SignalServiceKit
import UIKit

extension UIApplication {
    var currentAppIcon: AppIcon {
        if let alternateIconName, let appIcon = AppIcon(alternateIconName: alternateIconName) {
            return appIcon
        }
        return .default
    }
}

enum AppIcon: String {
    case `default` = "AppIcon"
    case white = "AppIcon-white"
    case color = "AppIcon-color"
    case night = "AppIcon-dark"
    case nightVariant = "AppIcon-dark-variant"
    case chat = "AppIcon-chat"
    case bubbles = "AppIcon-bubbles"
    case yellow = "AppIcon-yellow"
    case news = "AppIcon-news"
    case notes = "AppIcon-notes"
    case weather = "AppIcon-weather"
    case waves = "AppIcon-wave"
    // AstraSignal icons: generated cases
    case astraStar4Light = "AstraIcon-star4-light"
    case astraStar4Midnight = "AstraIcon-star4-midnight"
    case astraStar8Mono = "AstraIcon-star8-mono"
    case astraStar8Light = "AstraIcon-star8-light"
    case astraStar8Gold = "AstraIcon-star8-gold"
    case astraSparkleMono = "AstraIcon-sparkle-mono"
    case astraSparkleLight = "AstraIcon-sparkle-light"
    case astraSparkleRose = "AstraIcon-sparkle-rose"
    case astraBubbleMono = "AstraIcon-bubble-mono"
    case astraBubbleLight = "AstraIcon-bubble-light"
    case astraBubbleOcean = "AstraIcon-bubble-ocean"
    case astraOrbitMono = "AstraIcon-orbit-mono"
    case astraOrbitLight = "AstraIcon-orbit-light"
    case astraOrbitAurora = "AstraIcon-orbit-aurora"
    case astraCrescentMono = "AstraIcon-crescent-mono"
    case astraCrescentLight = "AstraIcon-crescent-light"
    case astraCrescentEmber = "AstraIcon-crescent-ember"
    case astraGhostMono = "AstraIcon-ghost-mono"
    case astraGhostLight = "AstraIcon-ghost-light"
    case astraGhostLavender = "AstraIcon-ghost-lavender"
    case astraConstellationMono = "AstraIcon-constellation-mono"
    case astraConstellationLight = "AstraIcon-constellation-light"
    case astraConstellationForest = "AstraIcon-constellation-forest"
    // AstraSignal icons: end cases

    // AstraSignal icons: generated list
    static let astraIcons: [AppIcon] = [
        .astraStar4Light,
        .astraStar4Midnight,
        .astraStar8Mono,
        .astraStar8Light,
        .astraStar8Gold,
        .astraSparkleMono,
        .astraSparkleLight,
        .astraSparkleRose,
        .astraBubbleMono,
        .astraBubbleLight,
        .astraBubbleOcean,
        .astraOrbitMono,
        .astraOrbitLight,
        .astraOrbitAurora,
        .astraCrescentMono,
        .astraCrescentLight,
        .astraCrescentEmber,
        .astraGhostMono,
        .astraGhostLight,
        .astraGhostLavender,
        .astraConstellationMono,
        .astraConstellationLight,
        .astraConstellationForest,
    ]
    // AstraSignal icons: end list

    init?(alternateIconName: String) {
        if let asset = AppIcon(rawValue: alternateIconName) {
            self = asset
        } else {
            owsFailDebug("Unknown alternative app icon name '\(alternateIconName)'")
            return nil
        }
    }

    var alternateIconName: String? {
        if case .default = self {
            nil
        } else {
            rawValue
        }
    }

    var previewImageResource: ImageResource {
        switch self {
        case .default: ImageResource.AppIconPreview.default
        case .white: ImageResource.AppIconPreview.white
        case .color: ImageResource.AppIconPreview.color
        case .night: ImageResource.AppIconPreview.dark
        case .nightVariant: ImageResource.AppIconPreview.darkVariant
        case .chat: ImageResource.AppIconPreview.chat
        case .bubbles: ImageResource.AppIconPreview.bubbles
        case .yellow: ImageResource.AppIconPreview.yellow
        case .news: ImageResource.AppIconPreview.news
        case .notes: ImageResource.AppIconPreview.notes
        case .weather: ImageResource.AppIconPreview.weather
        case .waves: ImageResource.AppIconPreview.wave
        // AstraSignal icons: generated previews
        case .astraStar4Light: ImageResource.AppIconPreview.astraStar4Light
        case .astraStar4Midnight: ImageResource.AppIconPreview.astraStar4Midnight
        case .astraStar8Mono: ImageResource.AppIconPreview.astraStar8Mono
        case .astraStar8Light: ImageResource.AppIconPreview.astraStar8Light
        case .astraStar8Gold: ImageResource.AppIconPreview.astraStar8Gold
        case .astraSparkleMono: ImageResource.AppIconPreview.astraSparkleMono
        case .astraSparkleLight: ImageResource.AppIconPreview.astraSparkleLight
        case .astraSparkleRose: ImageResource.AppIconPreview.astraSparkleRose
        case .astraBubbleMono: ImageResource.AppIconPreview.astraBubbleMono
        case .astraBubbleLight: ImageResource.AppIconPreview.astraBubbleLight
        case .astraBubbleOcean: ImageResource.AppIconPreview.astraBubbleOcean
        case .astraOrbitMono: ImageResource.AppIconPreview.astraOrbitMono
        case .astraOrbitLight: ImageResource.AppIconPreview.astraOrbitLight
        case .astraOrbitAurora: ImageResource.AppIconPreview.astraOrbitAurora
        case .astraCrescentMono: ImageResource.AppIconPreview.astraCrescentMono
        case .astraCrescentLight: ImageResource.AppIconPreview.astraCrescentLight
        case .astraCrescentEmber: ImageResource.AppIconPreview.astraCrescentEmber
        case .astraGhostMono: ImageResource.AppIconPreview.astraGhostMono
        case .astraGhostLight: ImageResource.AppIconPreview.astraGhostLight
        case .astraGhostLavender: ImageResource.AppIconPreview.astraGhostLavender
        case .astraConstellationMono: ImageResource.AppIconPreview.astraConstellationMono
        case .astraConstellationLight: ImageResource.AppIconPreview.astraConstellationLight
        case .astraConstellationForest: ImageResource.AppIconPreview.astraConstellationForest
        // AstraSignal icons: end previews
        }
    }
}
