import Foundation

enum PersonalityPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case angry
    case funny
    case anime
    case corporate

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .angry: return "Angry"
        case .funny: return "Funny"
        case .anime: return "Anime"
        case .corporate: return "Corporate"
        }
    }

    var subtitle: String {
        switch self {
        case .angry: return "Loud, sharp, unapologetic"
        case .funny: return "Meme energy, cartoon hits"
        case .anime: return "Dramatic stings & whooshes"
        case .corporate: return "Subtle UI ticks & sighs"
        }
    }

    /// System sound names (NSSound) used when no custom pack is loaded.
    var defaultMemeSoundNames: [String] {
        switch self {
        case .angry:
            return ["Basso", "Funk", "Sosumi"]
        case .funny:
            return ["Pop", "Purr", "Glass"]
        case .anime:
            return ["Blow", "Hero", "Submarine"]
        case .corporate:
            return ["Tink", "Pop", "Morse"]
        }
    }

    var secondarySoundNames: [String] {
        switch self {
        case .angry: return ["Ping"]
        case .funny: return ["Frog"]
        case .anime: return ["Crystal"]
        case .corporate: return ["Tink"]
        }
    }

    /// Curves how physical peak maps to IntensityLevel (higher = easier to max out).
    var intensityCurve: Double {
        switch self {
        case .angry: return 1.15
        case .funny: return 1.0
        case .anime: return 0.9
        case .corporate: return 1.25
        }
    }

    var reactionStyle: ReactionStyle {
        switch self {
        case .angry: return .heavyShake
        case .funny: return .bouncy
        case .anime: return .dramaticFlash
        case .corporate: return .minimal
        }
    }
}

enum ReactionStyle: String, Codable, Sendable {
    case heavyShake
    case bouncy
    case dramaticFlash
    case minimal
}
