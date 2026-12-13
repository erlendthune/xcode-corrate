import SwiftUI
import UIKit

struct SettingsHomeView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var settings: AppSettings
    @State private var isSpeakIntervalValid = true
    @State private var isRestHeartRateValid = true
    @State private var isMaxHeartRateValid = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Guide") {
                    Toggle("Show guide at startup", isOn: $settings.showGuideAtStartup)
                        .accessibilityIdentifier("settingsShowGuideAtStartup")
                    NavigationLink("Getting started") {
                        GettingStartedGuideView(settings: $settings)
                    }
                    .accessibilityIdentifier("settingsGettingStartedGuide")
                }
                Section("Audio") {
                    Stepper("Voice speed: \(settings.voiceRate, specifier: "%.2f")", value: $settings.voiceRate, in: 0.1...1.0, step: 0.05)
                    Toggle("Announce heart rate", isOn: $settings.heartRateAnnouncementsEnabled)
                        .accessibilityIdentifier("settingsHeartRateAnnouncements")
                    Text("Turn off to hear workout instructions without heart-rate readings. Connection warnings remain enabled. The speaker button controls all audio.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    WorkoutNumberInput(title: "Heart rate speak interval", unit: "s",
                                       value: $settings.heartRateSpeakIntervalSeconds, range: 0...120,
                                       isValid: $isSpeakIntervalValid, identifier: "settingsSpeakInterval")
                        .disabled(!settings.heartRateAnnouncementsEnabled)
                    if settings.heartRateAnnouncementsEnabled && settings.heartRateSpeakIntervalSeconds == 0 {
                        Text("Every received sample (when speech is not busy).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Heart Rate Baseline") {
                    WorkoutNumberInput(title: "Rest HR", unit: "bpm",
                                       value: $settings.restHeartRate, range: 30...100,
                                       isValid: $isRestHeartRateValid, identifier: "settingsRestHeartRate")
                    WorkoutNumberInput(title: "Max HR", unit: "bpm",
                                       value: $settings.maxHeartRate, range: 120...220,
                                       isValid: $isMaxHeartRateValid, identifier: "settingsMaxHeartRate")
                    
                    Divider()
                    
                    Toggle("Auto-update rest HR", isOn: $settings.autoUpdateRestHeartRate)
                    Toggle("Auto-update max HR", isOn: $settings.autoUpdateMaxHeartRate)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismissKeyboard()
                        dismiss()
                    }
                    .disabled(!isSpeakIntervalValid || !isRestHeartRateValid || !isMaxHeartRateValid)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { dismissKeyboard() }
                }
            }
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
