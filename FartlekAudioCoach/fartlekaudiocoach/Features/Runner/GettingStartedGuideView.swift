import SwiftUI

struct GettingStartedGuideView: View {
    @Binding var settings: AppSettings
    var showsDoneButton = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                Text("Welcome to Fartlek Audio Coach")
                    .font(.headline)
                Text("Use live heart-rate readings and spoken cues to guide your effort and recovery. Follow these steps before your first workout.")
                Toggle("Show guide at startup", isOn: $settings.showGuideAtStartup)
                    .accessibilityIdentifier("guideShowAtStartup")
                Text("Leave this on to see the guide each time you launch the app. You can change it in Settings and reopen the guide from Help at any time.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("1. Connect a heart-rate monitor") {
                Text("Enable Bluetooth on your iPhone and allow Bluetooth access when asked. Wear your chest strap or enable heart-rate broadcasting on a compatible watch.")
                Text("On the main screen, tap the selection button beside Monitor, then select your device. Wait for a live heart-rate reading. Start Session is only available when heart-rate data is arriving.")
                DisclosureGroup("Using a Garmin watch") {
                    GarminMonitorGuideContent()
                }
                .accessibilityIdentifier("guideGarminSetup")
            }
            Section("2. Check your heart-rate settings") {
                Text("Tap the selection button beside the heart-rate display to open Settings. Set your maximum heart rate to an appropriate value: workout targets use percentages of this number. Resting heart rate and automatic baseline updates can also be adjusted here.")
                Text("The default maximum is a starting value, not a measurement of your personal maximum. Choose targets appropriate for your fitness and health.")
            }
            Section("3. Choose your workout") {
                Text("Tap the selection button beside Session. Pick a template or create a custom workout, review its warmup and targets in the editor, then tap Use Workout to load it onto the main screen.")
                Text("For interval workouts, speed up to the upper heart-rate target and slow down to the lower target to finish each repetition. Blocks group repetitions. Stay in range workouts instead coach you between two targets until you stop the session.")
            }
            Section("4. Turn on spoken coaching") {
                Text("Audio starts muted. Tap the speaker button at the top right to enable coaching. In Settings, adjust voice speed and the heart-rate announcement interval, or turn off Announce heart rate to hear workout instructions without regular readings.")
                Text("Tap the heart-rate number to switch between BPM and percent of maximum. Tap the heart icon or zone name for heart-rate zone guidance.")
            }
            Section("5. Start, train, and stop") {
                Text("With your monitor connected and a workout selected, tap Start Session. Follow the warmup, effort, and recovery cues. Use Stop Session when you are finished.")
                Text("You can lock the screen or use another app while the monitor continues sending data. Do not force-quit the app; background coaching depends on Bluetooth updates and iOS.")
                Text("Keep your attention on your surroundings and stop exercising if you feel unwell. This app is a training aid, not a medical device.")
            }
        }
        .navigationTitle("Getting started")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Get started") { dismiss() }
                        .accessibilityIdentifier("dismissStartupGuide")
                }
            }
        }
    }
}

/// Shared by onboarding and Help so Bluetooth compatibility advice stays consistent.
struct GarminMonitorGuideContent: View {
    var body: some View {
        Group {
            Text("Many current Garmin watches can broadcast their heart rate, so you may not need a separate chest strap. This app requires Bluetooth Low Energy heart-rate broadcasting. Some older Garmin watches broadcast only over ANT+ and cannot connect directly to this iPhone app; pairing with Garmin Connect alone does not enable broadcasting.")
                .accessibilityIdentifier("garminBroadcastCompatibility")
            Text("Broadcast manually: wear the watch snugly and open its heart-rate settings. On many models, hold UP/MENU, then go to Settings → Sensors & Accessories → Wrist Heart Rate → Broadcast Heart Rate. Other models put this under Health & Wellness → Wrist Heart Rate. Start broadcasting, then open Monitor selection in this app and select the watch.")
            Text("Broadcast automatically for activities: in the watch’s Wrist Heart Rate settings, enable Broadcast During Activity if available. Broadcasting then starts when you start an activity on the watch and ends when you finish it. On models with an activity-specific option, open the activity (for example Run), open its settings, and enable Broadcast Heart Rate. Repeat for each activity you want to use with the app.")
                .accessibilityIdentifier("garminAutomaticBroadcast")
            Text("Menu names and Bluetooth support vary by model and software version. Start the activity on the watch as well as the session in this app, and confirm that live BPM appears before training. If the watch is missing, check that broadcasting is active, keep it near the iPhone, and disconnect other Bluetooth receivers that may be using it. Consult your watch’s manual for the exact steps.")
            Link("Garmin: compatible watches and heart-rate broadcasting",
                 destination: URL(string: "https://support.garmin.com/en-US/?faq=Zj1947s6pqAHzBCAhLhrC9")!)
                .accessibilityIdentifier("garminBroadcastSupport")
            Link("Find your Garmin owner’s manual",
                 destination: URL(string: "https://support.garmin.com/ql/?focus=manuals")!)
        }
    }
}
