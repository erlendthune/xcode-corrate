import StoreKit
import SwiftUI

enum AppMenuDestination: String, Identifiable {
    case purchase, help, heartRateZones, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .purchase: return "Buy app"
        case .help: return "Help"
        case .heartRateZones: return "Heart Rate Zones"
        case .about: return "About"
        }
    }
}

struct AppMenuView: View {
    let destination: AppMenuDestination
    @ObservedObject var purchaseManager: PurchaseManager
    @ObservedObject var runnerModel: RunnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var restoreMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                switch destination {
                case .purchase:
                    purchaseContent
                case .help:
                    helpContent
                case .heartRateZones:
                    HeartRateZonesContent(
                        maxHeartRate: runnerModel.settings.maxHeartRate,
                        currentBPM: runnerModel.isHeartRateMissing ? nil : runnerModel.latestSample?.bpm
                    )
                case .about:
                    aboutContent
                }
            }
            .navigationTitle(destination.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .task {
            if destination == .purchase && purchaseManager.product == nil {
                await purchaseManager.refresh()
            }
        }
    }

    @ViewBuilder
    private var purchaseContent: some View {
        Section("Support the app") {
            Text("All features and workouts are available without purchasing. A support announcement plays every 10 minutes while monitoring with audio enabled. A one-time purchase removes that announcement.")
            if purchaseManager.isPremium {
                Label("Thank you! Support announcements are turned off.", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            } else if let product = purchaseManager.product {
                Button("Buy for \(product.displayPrice)") {
                    Task {
                        restoreMessage = nil
                        purchaseManager.errorMessage = nil
                        await purchaseManager.purchase()
                    }
                }
                .disabled(purchaseManager.isLoading)
                .accessibilityIdentifier("buyFullCoach")
            } else if !purchaseManager.isLoading {
                Text("Purchase details are unavailable. Check your internet connection and try again.")
                    .foregroundStyle(.secondary)
                Button("Retry") {
                    Task {
                        purchaseManager.errorMessage = nil
                        await purchaseManager.refresh()
                    }
                }
            }
            if purchaseManager.isLoading {
                ProgressView("Contacting the App Store…")
            }
        }
        Section {
            Button("Restore Purchases") {
                Task {
                    purchaseManager.errorMessage = nil
                    restoreMessage = nil
                    await purchaseManager.restore()
                    if purchaseManager.errorMessage == nil {
                        restoreMessage = purchaseManager.isPremium
                            ? "Purchase restored. Support announcements are turned off."
                            : "No previous purchase was found for this Apple Account."
                    }
                }
            }
            .disabled(purchaseManager.isLoading)
            .accessibilityIdentifier("restorePurchases")
            if let restoreMessage {
                Text(restoreMessage)
                    .foregroundStyle(.secondary)
            }
            if let error = purchaseManager.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
            }
        }
    }

    private var helpContent: some View {
        Group {
            Section("Learn more") {
                NavigationLink("Getting started") {
                    GettingStartedGuideView(settings: Binding(
                        get: { runnerModel.settings },
                        set: { runnerModel.updateSettings($0) }
                    ))
                }
                .accessibilityIdentifier("gettingStartedGuide")
                NavigationLink("History of fartlek") {
                    Form {
                        fartlekHistoryContent
                    }
                    .navigationTitle("History of fartlek")
                    .navigationBarTitleDisplayMode(.inline)
                }
                .accessibilityIdentifier("fartlekHistory")
                NavigationLink("Workout template guide") {
                    WorkoutTemplateGuideView()
                }
                .accessibilityIdentifier("workoutTemplateGuide")
            }
            Section("Connect your monitor") {
                Text("Enable Bluetooth and put your monitor into heart-rate broadcasting mode. Open the Monitor selection button and select your device. Start Session becomes available once connected and receiving heart-rate data.")
                DisclosureGroup("Using a Garmin watch") {
                    GarminMonitorGuideContent()
                }
                .accessibilityIdentifier("helpGarminSetup")
            }
            Section("Set up a workout") {
                Text("Open the Session selection button to choose a workout and edit warmup minutes, lower and upper heart-rate targets, and repetition count. Targets are percentages of your maximum heart rate.")
                Text("After warmup, slow down to the lower target if needed. Each repetition consists of a faster effort followed by recovery: speed up to the upper target, then slow down to the lower target to complete the repetition. A block is a group of repetitions.")
                Text("Stay in range workouts work differently: after warmup, coaching helps you stay between the lower and upper targets until you stop the session yourself.")
            }
            Section("Heart rate and audio") {
                Text("Tap the heart-rate number to switch between BPM and percent of maximum. Tap the heart icon or zone name to view heart rate zones and their training guidance.")
                Text("Use the speaker button at the top right to enable or disable audio. Tap the cue countdown to hear the current number and time until the next heart-rate announcement.")
                Text("In Settings, adjust voice speed, speech interval, resting heart rate, and maximum heart rate. A speech interval of 0 announces every received heart-rate sample; other values specify seconds between announcements.")
            }
            Section("Background use") {
                Text("With a connected monitor sending data, Bluetooth updates can advance the workout and trigger audio while the screen is locked or another app is open. Do not force-quit the app. Background timing depends on iOS and incoming Bluetooth updates.")
            }
            Section("Train safely") {
                Text("Use targets appropriate for your fitness and health. Stop exercising if you feel unwell. This app is a training aid, not a medical device.")
            }
        }
    }

    @ViewBuilder
    private var fartlekHistoryContent: some View {
        Section("Swedish speed play") {
            Text("Fartlek means speed play in Swedish. Coach Gösta Holmér developed the approach in Sweden in the 1930s to help cross-country runners combine endurance training with changes of pace.")
            Text("Instead of following only fixed track intervals, runners mixed faster stretches with easier running, often using the terrain, landmarks, and how they felt to decide when to change pace. Recovery was part of the continuous run, rather than necessarily a complete stop.")
        }
        Section("From trails to heart-rate coaching") {
            Text("The idea spread beyond Sweden and remains a flexible way to add variety to endurance exercise. Traditional fartlek is often less structured than interval training.")
            Text("Fartlek Audio Coach takes inspiration from that alternating effort and recovery, but adds structure through heart-rate targets and spoken cues. Its pyramids change intensity rather than prescribing the time or distance of each effort. The steady zone templates are alternatives for sustained training, not traditional fartlek sessions.")
        }
        Section("Further reading") {
            Link("Fartlek: Sweden’s gift to running — The Guardian (2015)",
                 destination: URL(string: "https://www.theguardian.com/lifeandstyle/the-running-blog/2015/jun/09/fartlek-swedens-gift-to-running")!)
        }
    }

    @ViewBuilder
    private var aboutContent: some View {
        Section {
            Text("Fartlek Audio Coach")
                .font(.headline)
            Text("Heart-rate-guided interval training with spoken coaching.")
            LabeledContent("Version", value: version)
        }
        Section("From Corrate to Fartlek Audio Coach") {
            Text("Erlend Thune created the original app, known as Corrate, to make it easier to stay in the intended heart-rate zone while training or competing. Spoken heart-rate readings meant less time looking at a screen and more attention on the activity.")
            Text("Corrate’s App Store history reaches back to 2015. It added fartlek interval training in 2020 and remains available on the App Store. Fartlek Audio Coach builds on that idea with heart-rate-guided workout templates and spoken effort and recovery cues.")
            Link("Corrate on the App Store",
                 destination: URL(string: "https://apps.apple.com/app/corrate/id1014082292")!)
                .accessibilityIdentifier("corrateAppStore")
        }
        Section("The inspiration") {
            Text("The original inspiration was an article by a multiple Ironman winner, remembered for comparing a lawn-mower engine with a turbocharged jet engine. It sparked the idea of using heart-rate feedback to guide training.")
            Text("A possible match is Working your heart by six-time Ironman World Champion Mark Allen. It discusses building an aerobic foundation with heart-rate-guided training before adding speed work. The exact remembered headline and engine comparison have not been verified, so this is related reading rather than a confirmed identification.")
            Link("Working your heart — Mark Allen (2012 repost)",
                 destination: URL(string: "https://drnicksrunningblog.com/2012/10/16/how-mark-allen-improved-his-speed-by-slowing-down-with-a-heart-rate-monitor/")!)
            Text("The app’s templates are starting points, not Mark Allen’s training plan or an endorsement by him. Their targets use percentages of maximum heart rate, not his maximum aerobic heart-rate formula.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var version: String {
        let release = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(release) (\(build))"
    }
}

private struct WorkoutTemplateGuideView: View {
    private struct Reference: Identifiable {
        let id: String
        let title: String
        let url: URL

        static let easyRunning = Reference(
            id: "easy-running", title: "Zone 2 running — Runner’s World (coaching guide)",
            url: URL(string: "https://www.runnersworld.com/uk/training/beginners/a64914113/zone-2-running/")!
        )
        static let zone2Review = Reference(
            id: "zone2-review", title: "Much Ado About Zone 2 — Storoschuk et al. (2025 review)",
            url: URL(string: "https://link.springer.com/article/10.1007/s40279-025-02261-y")!
        )
        static let intervalStudy = Reference(
            id: "interval-study", title: "Aerobic intervals and VO₂ max — Helgerud et al. (2007 study)",
            url: URL(string: "https://europepmc.org/article/MED/17414804")!
        )
        static let fartlek = Reference(
            id: "fartlek-guide", title: "Fartlek training — Coach (England Athletics coach Lewis Moses)",
            url: URL(string: "https://www.coachweb.com/running/5540/fartlek-hiit-for-runners")!
        )
        static let pyramid = Reference(
            id: "pyramid-guide", title: "Interval and pyramid sessions — Runner’s World (coaching guide)",
            url: URL(string: "https://www.runnersworld.com/uk/training/a773582/tempo-running/")!
        )
        static let threshold = Reference(
            id: "threshold-guide", title: "Lactate threshold training — Coach / Pure Sports Medicine",
            url: URL(string: "https://www.coachweb.com/running/8141/why-the-lactate-threshold-is-important-for-runners-and-how-can-you-improve-it")!
        )
        static let thresholdReview = Reference(
            id: "threshold-review", title: "Training and lactate/ventilatory thresholds — Londeree (1997 meta-analysis)",
            url: URL(string: "https://europepmc.org/article/MED/9219214")!
        )
        static let tempo = Reference(
            id: "tempo-guide", title: "Tempo training — Runner’s World (Jack Daniels / Pete Pfitzinger)",
            url: URL(string: "https://www.runnersworld.com/uk/training/a773601/what-is-tempo-running-and-how-do-i-do-it/")!
        )
    }

    private struct Entry: Identifiable {
        let workout: PyramidWorkout
        let explanation: String
        let rationale: String
        let references: [Reference]

        var id: UUID { workout.id }
    }

    private let entries: [Entry] = [
        Entry(
            workout: .easyRecovery,
            explanation: "A very easy, steady option between demanding sessions. After warmup, stay within the target range until you stop the session yourself. Walking may be appropriate. Keep the effort comfortable and choose a duration that suits how you feel; resting completely is also an option.",
            rationale: "Runner’s World describes easier running as a way to accumulate activity with less fatigue than harder sessions. Its guidance discusses Zone 2, not this lower 50–60% band. This preset offers an easy activity option, not a scientifically validated recovery treatment or a promise of faster recovery. Adjust the targets if they do not reflect an easy effort for you.",
            references: [.easyRunning]
        ),
        Entry(
            workout: .gentleFartlek,
            explanation: "Four repetitions with recovery to 60% and effort to 75% of maximum heart rate. A less demanding introduction than Flat Fartlek, with fewer repetitions and lower targets. Start with an established comfortable exercise routine, increase effort gradually, and walk during recovery if needed.",
            rationale: "Coach describes varied-effort fartlek as a way to develop pacing awareness, endurance, and training variety after building an aerobic base. This is the rationale for a gentler introduction, not evidence for exactly four repetitions or these 60–75% targets. Effort durations depend on your heart-rate response rather than a timer.",
            references: [.fartlek]
        ),
        Entry(
            workout: .zone2LowAerobic,
            explanation: "A steady, easier session for aerobic base work. Adjust your pace to stay in the range rather than alternating hard efforts and recovery. Choose a duration appropriate to your fitness and stop the session when finished.",
            rationale: "Runner’s World describes easy running as a way to build endurance and accumulate training with less fatigue than harder sessions. The 2025 review cautions that Zone 2 has not been shown to be the uniquely optimal intensity for mitochondrial or fat-oxidation improvements. A 60–70% target is a starting estimate, not a measured physiological threshold.",
            references: [.easyRunning, .zone2Review]
        ),
        Entry(
            workout: .vo2MaxIntervals,
            explanation: "Four demanding efforts with lower-intensity recovery between them. Intended for experienced exercisers seeking a harder interval session. The name describes the training emphasis, not a measurement or guarantee of VO₂ max improvement.",
            rationale: "Helgerud and colleagues found improved VO₂ max with high-intensity interval training in moderately trained men over eight weeks. Their 4 × 4-minute protocol held efforts at 90–95% of maximum heart rate with timed active recovery. This app switches phases when targets are reached; four trips to 92% are not equivalent to that studied protocol.",
            references: [.intervalStudy]
        ),
        Entry(
            workout: .flatFartlek,
            explanation: "Eight repetitions with the same effort and recovery targets throughout. Flat refers to the unchanging target pattern, not a requirement to train on flat terrain. A simple introduction to the app’s heart-rate-triggered intervals.",
            rationale: "Coach’s guidance explains how alternating faster running and active recovery can develop endurance, pacing awareness, and training variety. It supports the fartlek approach, not a specific benefit from eight repetitions or the app’s 70–80% targets.",
            references: [.fartlek]
        ),
        Entry(
            workout: .classicPyramid,
            explanation: "Five blocks build toward a higher-intensity peak, then return through the earlier targets. Repetition counts follow 6–3–1–3–6. Unlike a time-based pyramid, the shape comes from changing heart-rate targets. The peak is demanding; lower it if needed.",
            rationale: "Runner’s World presents pyramids as a way to vary interval sessions, which can help develop speed and fitness. Its examples change interval duration and pace. They do not validate this heart-rate pyramid, its 6–3–1–3–6 sequence, or a special advantage from reaching 95%.",
            references: [.pyramid]
        ),
        Entry(
            workout: .staircase,
            explanation: "Four blocks of three repetitions, with effort and recovery targets rising at each step. There is no descending half. A progressively harder session for practising changes of intensity; ease off if the later steps are too demanding.",
            rationale: "Coach describes varied-effort fartlek as a way to practise pacing and changes of speed while providing an endurance stimulus. That is the rationale for this progressive pattern; the source does not test this staircase or establish that rising targets are better than constant ones.",
            references: [.fartlek]
        ),
        Entry(
            workout: .thresholdWaves,
            explanation: "Six blocks of two repetitions alternate between two harder target ranges. This creates repeated waves of intensity rather than one peak. Threshold is a training theme: these percentages do not identify your personal lactate threshold.",
            rationale: "Pure Sports Medicine’s coaching guidance describes repeated efforts around an individually assessed threshold to develop the ability to sustain a faster pace. Londeree’s meta-analysis supports threshold improvements from training, with responses differing by fitness level. Neither source validates these six waves; the preset ranges may not straddle your own threshold.",
            references: [.threshold, .thresholdReview]
        ),
        Entry(
            workout: .zone4HighAerobic,
            explanation: "A sustained hard session rather than repeated intervals. Stay within the target range until you stop the session yourself. In the app’s five-zone model this is Zone 4, not easy endurance work; use it selectively and allow recovery.",
            rationale: "Runner’s World explains how sustained, comfortably hard tempo training can develop threshold pace and preparation for longer races. Londeree’s review discusses improvements in lactate and ventilatory thresholds. This is related training guidance, not proof that every effort at 80–90% is a tempo effort or that an unlimited-duration session is appropriate.",
            references: [.tempo, .thresholdReview]
        )
    ]

    var body: some View {
        Form {
            Section("How to read the templates") {
                Text("All targets are percentages of your configured maximum heart rate. Every built-in template starts with a 10-minute warmup. You can edit the targets and warmup to suit your needs.")
                Text("For intervals, increase effort until the upper target is reached, then recover until the lower target is reached. Times and distances vary with your heart-rate response. Stay in range sessions continue until you stop them.")
                Text("Heart rate responds with a delay and varies with heat, fatigue, and other factors. Do not sprint just to chase a number. Use perceived effort alongside the readings, and finish with an easy cooldown.")
            }
            Section("What the sources support") {
                Text("The links below explain the training approaches behind the presets. Research studies and coaching guidance are labelled separately. None of these sources evaluates the app’s exact heart-rate-triggered sequences, repetition counts, or workout duration, and no preset guarantees an improvement.")
                    .accessibilityIdentifier("templateEvidenceDisclaimer")
            }
            ForEach(entries) { entry in
                Section(entry.workout.name) {
                    Text(entry.explanation)
                    LabeledContent("Mode", value: entry.workout.mode.title)
                    ForEach(Array(entry.workout.blocks.enumerated()), id: \.element.id) { index, block in
                        if entry.workout.mode == .stayInRange {
                            Text("Stay between \(block.lowerHR)% and \(block.upperHR)% of maximum heart rate.")
                        } else {
                            Text("Block \(index + 1): \(block.iterations) repetitions — effort to \(block.upperHR)%, recovery to \(block.lowerHR)%.")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    Text("Sources and training rationale")
                        .font(.subheadline.weight(.semibold))
                    Text(entry.rationale)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ForEach(entry.references) { reference in
                        Link(reference.title, destination: reference.url)
                            .accessibilityIdentifier("templateReference-\(entry.workout.name)-\(reference.id)")
                    }
                }
            }
            Section("Choose a suitable effort") {
                Text("Zone labels vary between training systems, and these presets are not personalised exercise prescriptions. Start conservatively, especially with the higher targets. Stop if you feel unwell and seek professional guidance if you are unsure which intensity is appropriate for you.")
            }
        }
        .navigationTitle("Workout template guide")
        .navigationBarTitleDisplayMode(.inline)
    }
}
