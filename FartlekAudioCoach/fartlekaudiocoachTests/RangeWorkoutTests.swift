import Foundation
import Testing
@testable import fartlekaudiocoach

@MainActor
struct RangeWorkoutTests {
    @Test(arguments: [PyramidWorkout.easyRecovery, .zone2LowAerobic, .zone4HighAerobic], [true, false])
    func coachesBoundariesWithoutCycling(workout: PyramidWorkout, displayInBPM: Bool) throws {
        let decoded = try JSONDecoder().decode(PyramidWorkout.self, from: JSONEncoder().encode(workout))
        #expect(decoded == workout)
        let session = decoded.asSessionTemplate()
        #expect(session.mode == .stayInRange)
        #expect(try JSONDecoder().decode(SessionTemplate.self, from: JSONEncoder().encode(session)) == session)
        let block = try #require(session.blocks.first)
        let lower = block.lowerTargetPercent
        let upper = block.upperTargetPercent
        let engine = DefaultSessionEngine()
        engine.reset(session: session)
        let start = Date()
        var settings = AppSettings.default
        settings.displayMode = displayInBPM ? .bpm : .percent
        func consume(_ percent: Int, after seconds: Int = 601) -> [SessionCue] {
            let now = start.addingTimeInterval(Double(seconds))
            return engine.consume(sample: HeartRateSample(bpm: percent, percent: percent, timestamp: now),
                                  settings: settings, now: now)
        }
        #expect(consume(lower - 1, after: 0) == [.warmupStarted(minutes: 10)])
        #expect(consume(upper + 1, after: 59).isEmpty)
        #expect(consume(lower - 1, after: 600).isEmpty)
        #expect(consume(lower - 1) == [.speedUpToStayInRange(lower: lower, upper: upper)])
        #expect(consume(lower - 2).isEmpty)
        #expect(consume(lower, after: 631) == [.stayInRange(lower: lower, upper: upper)])
        #expect(consume(upper, after: 632).isEmpty)
        #expect(consume(upper + 1, after: 661) == [.slowDownToStayInRange(lower: lower, upper: upper)])
        #expect(consume(upper + 2, after: 662).isEmpty)
        #expect(consume(upper, after: 691) == [.stayInRange(lower: lower, upper: upper)])
        #expect(consume(upper + 1, after: 721) == [.slowDownToStayInRange(lower: lower, upper: upper)])
        #expect(consume(lower - 1, after: 751) == [.speedUpToStayInRange(lower: lower, upper: upper)])
        #expect(consume((lower + upper) / 2, after: 781) == [.stayInRange(lower: lower, upper: upper)])
        #expect(consume(lower, after: 3600).isEmpty)
        #expect(consume(upper, after: 7200).isEmpty)
        // A new run must not inherit the previous range state.
        engine.reset(session: session)
        #expect(consume(lower, after: 0) == [.warmupStarted(minutes: 10)])
        #expect(consume(lower, after: 600).isEmpty)
        #expect(consume(lower) == [.stayInRange(lower: lower, upper: upper)])
    }

    @Test(arguments: [55, 65, 75])
    func noWarmupStartsWithAppropriateGuidance(percent: Int) {
        let engine = DefaultSessionEngine()
        let session = SessionTemplate(name: "Range", blocks: [
            SessionBlock(repetitions: 1, lowerTargetPercent: 60, upperTargetPercent: 70)
        ], mode: .stayInRange)
        engine.reset(session: session)
        let now = Date()
        let sample = HeartRateSample(bpm: percent, percent: percent, timestamp: now)
        #expect(engine.consume(sample: sample, settings: .default, now: now).isEmpty)
        let expected: SessionCue = percent < 60
            ? .speedUpToStayInRange(lower: 60, upper: 70)
            : percent > 70 ? .slowDownToStayInRange(lower: 60, upper: 70)
            : .stayInRange(lower: 60, upper: 70)
        #expect(engine.consume(sample: sample, settings: .default, now: now) == [expected])
    }

    @Test(arguments: [79, 91])
    func rangeGuidanceCooldownSuppressesBoundaryChatter(outside: Int) {
        let engine = DefaultSessionEngine()
        let session = SessionTemplate(name: "Range", blocks: [
            SessionBlock(repetitions: 1, lowerTargetPercent: 80, upperTargetPercent: 90)
        ], mode: .stayInRange)
        engine.reset(session: session)
        let start = Date()
        func consume(_ percent: Int, at seconds: TimeInterval) -> [SessionCue] {
            let now = start.addingTimeInterval(seconds)
            return engine.consume(sample: HeartRateSample(bpm: percent, percent: percent, timestamp: now),
                                  settings: .default, now: now)
        }
        let correction: SessionCue = outside < 80
            ? .speedUpToStayInRange(lower: 80, upper: 90)
            : .slowDownToStayInRange(lower: 80, upper: 90)
        #expect(consume(outside, at: 0).isEmpty)
        #expect(consume(outside, at: 0) == [correction])
        for second in 1..<30 {
            #expect(consume(second.isMultiple(of: 2) ? outside : 85, at: Double(second)).isEmpty)
        }
        // Returning outside does not repeat the last instruction, even at expiry.
        #expect(consume(outside, at: 30).isEmpty)
        #expect(consume(85, at: 31) == [.stayInRange(lower: 80, upper: 90)])
        #expect(consume(outside, at: 32).isEmpty)
        #expect(consume(outside, at: 60.9).isEmpty)
        // No new crossing is needed once the cooldown expires.
        #expect(consume(outside, at: 61) == [correction])
        // A suppressed crossing must not produce stale guidance later.
        let opposite = outside < 80 ? 91 : 79
        #expect(consume(opposite, at: 62).isEmpty)
        #expect(consume(85, at: 91) == [.stayInRange(lower: 80, upper: 90)])
        #expect(consume(85, at: 200).isEmpty)
        engine.reset(session: session)
        #expect(consume(outside, at: 201).isEmpty)
        #expect(consume(outside, at: 201) == [correction])
    }

    @Test func rangeModeRequiresExactlyOneBand() throws {
        let blocks = PyramidWorkout.classicPyramid.blocks
        #expect(throws: PyramidWorkout.ValidationError.rangeRequiresSingleBlock) {
            try PyramidWorkout(name: "Invalid range", blocks: [], mode: .stayInRange)
        }
        #expect(throws: PyramidWorkout.ValidationError.rangeRequiresSingleBlock) {
            try PyramidWorkout(name: "Invalid range", blocks: blocks, mode: .stayInRange)
        }
        var interval = PyramidWorkout.classicPyramid
        #expect(throws: PyramidWorkout.ValidationError.rangeRequiresSingleBlock) {
            try interval.setMode(.stayInRange)
        }
        #expect(interval == .classicPyramid)
        var range = PyramidWorkout.zone2LowAerobic
        #expect(throws: PyramidWorkout.ValidationError.rangeRequiresSingleBlock) {
            try range.setBlocks(blocks)
        }
        #expect(range == .zone2LowAerobic)
    }

    @Test func savedCopiesAndModeChangesPreserveRangeCoaching() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("workouts.json")
        let storage = WorkoutStorageManager(fileURL: url)
        let model = PyramidWorkoutEditorModel(workout: .zone2LowAerobic, storageManager: storage)
        model.saveName = "My range"
        var block = try #require(model.workout.blocks.first)
        block.lowerHR = 62
        block.upperHR = 68
        model.updateBlock(block)
        #expect(model.saveWorkout())
        #expect(!model.workout.isBuiltIn)
        #expect(model.workout.mode == .stayInRange)
        let saved = model.workout
        #expect(WorkoutStorageManager(fileURL: url).workouts.contains(saved))
        #expect(saved.asSessionTemplate().mode == .stayInRange)
        model.setMode(.intervals)
        #expect(model.hasUnsavedChanges)
        model.discardChanges()
        #expect(model.workout == saved)
        model.addBlock()
        #expect(model.workout == saved)
        model.removeBlock(id: block.id)
        #expect(model.workout == saved)
        model.setMode(.intervals)
        model.addBlock()
        let twoBlocks = model.workout
        model.setMode(.stayInRange)
        #expect(model.workout == twoBlocks)
        #expect(model.errorMessage != nil)
    }
}
