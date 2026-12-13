import Foundation
import Testing
@testable import fartlekaudiocoach

struct StartupGuideSettingsTests {
    @Test func guideIsEnabledByDefault() {
        #expect(AppSettings.default.showGuideAtStartup)
    }

    @Test func olderSettingsEnableGuideWithoutLosingPreferences() throws {
        var original = AppSettings.default
        original.maxHeartRate = 192
        original.audioEnabled = true
        original.heartRateAnnouncementsEnabled = false
        let encoded = try JSONEncoder().encode(original)
        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json.removeValue(forKey: "showGuideAtStartup")
        let oldData = try JSONSerialization.data(withJSONObject: json)
        let migrated = try JSONDecoder().decode(AppSettings.self, from: oldData)
        #expect(migrated == original)
        #expect(migrated.showGuideAtStartup)
    }

    @Test(arguments: [true, false])
    func guidePreferenceSurvivesEncoding(enabled: Bool) throws {
        var settings = AppSettings.default
        settings.showGuideAtStartup = enabled
        let data = try JSONEncoder().encode(settings)
        let restored = try JSONDecoder().decode(AppSettings.self, from: data)
        #expect(restored == settings)
    }
}
