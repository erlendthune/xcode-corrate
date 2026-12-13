import Foundation

enum HeartRateDisplayMode: String, Codable {
    case bpm
    case percent
}

struct AppSettings: Codable, Equatable {
    var audioEnabled: Bool
    var voiceRate: Double
    var heartRateSpeakIntervalSeconds: Int
    var displayMode: HeartRateDisplayMode
    var restHeartRate: Int
    var maxHeartRate: Int
    var autoUpdateRestHeartRate: Bool
    var autoUpdateMaxHeartRate: Bool
    var heartRateAnnouncementsEnabled: Bool = true
    var showGuideAtStartup: Bool = true

    static let `default` = AppSettings(
        audioEnabled: false,
        voiceRate: 0.35,
        heartRateSpeakIntervalSeconds: 20,
        displayMode: .percent,
        restHeartRate: 60,
        maxHeartRate: 185,
        autoUpdateRestHeartRate: false,
        autoUpdateMaxHeartRate: false
    )
}

extension AppSettings {
    private enum CodingKeys: String, CodingKey {
        case audioEnabled, voiceRate, heartRateSpeakIntervalSeconds, displayMode
        case restHeartRate, maxHeartRate, autoUpdateRestHeartRate, autoUpdateMaxHeartRate
        case heartRateAnnouncementsEnabled
        case showGuideAtStartup
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        audioEnabled = try values.decode(Bool.self, forKey: .audioEnabled)
        voiceRate = try values.decode(Double.self, forKey: .voiceRate)
        heartRateSpeakIntervalSeconds = try values.decode(Int.self, forKey: .heartRateSpeakIntervalSeconds)
        displayMode = try values.decode(HeartRateDisplayMode.self, forKey: .displayMode)
        restHeartRate = try values.decode(Int.self, forKey: .restHeartRate)
        maxHeartRate = try values.decode(Int.self, forKey: .maxHeartRate)
        autoUpdateRestHeartRate = try values.decode(Bool.self, forKey: .autoUpdateRestHeartRate)
        autoUpdateMaxHeartRate = try values.decode(Bool.self, forKey: .autoUpdateMaxHeartRate)
        // Older installations announced heart rate whenever audio was enabled.
        heartRateAnnouncementsEnabled = try values.decodeIfPresent(Bool.self, forKey: .heartRateAnnouncementsEnabled) ?? true
        showGuideAtStartup = try values.decodeIfPresent(Bool.self, forKey: .showGuideAtStartup) ?? true
    }
}
