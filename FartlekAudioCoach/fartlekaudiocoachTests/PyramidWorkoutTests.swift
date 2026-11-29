import Foundation
import Testing
@testable import fartlekaudiocoach

@MainActor
struct PyramidWorkoutTests {
    private func blocks(count: Int) -> [HeartRateInterval] {
        (0..<count).map { _ in
            HeartRateInterval(iterations: 3, lowerHR: 70, upperHR: 85)
        }
    }

    @Test func intervalRoundTrips() throws {
        let interval = HeartRateInterval(iterations: 4, lowerHR: 65, upperHR: 80)
        let data = try JSONEncoder().encode(interval)
        #expect(try JSONDecoder().decode(HeartRateInterval.self, from: data) == interval)
        #expect(Set([interval, interval]).count == 1)
    }

    @Test func workoutRoundTrips() throws {
        let workout = try PyramidWorkout(
            name: "Custom Pyramid",
            warmupSeconds: 90,
            blocks: blocks(count: 6),
            isFavorite: true,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = try JSONEncoder().encode(workout)
        let decoded = try JSONDecoder().decode(PyramidWorkout.self, from: data)
        #expect(decoded == workout)
        #expect(Set([workout, decoded]).count == 1)
    }

    @Test func defaultsAndUniqueIdentifiers() throws {
        let first = try PyramidWorkout(name: "First", blocks: blocks(count: 1))
        let second = try PyramidWorkout(name: "Second", blocks: blocks(count: 1))
        #expect(first.id != second.id)
        #expect(first.blocks[0].id != second.blocks[0].id)
        #expect(first.warmupSeconds == 0)
        #expect(!first.isFavorite)
        #expect(!first.isBuiltIn)
    }

    @Test func rejectsMoreThanSixBlocks() {
        #expect(throws: PyramidWorkout.ValidationError.tooManyBlocks) {
            try PyramidWorkout(name: "Too many", blocks: blocks(count: 7))
        }
    }

    @Test func blockReplacementPreservesLimit() throws {
        var workout = try PyramidWorkout(name: "Editable", blocks: blocks(count: 1))
        try workout.setBlocks(blocks(count: 6))
        let original = workout
        #expect(throws: PyramidWorkout.ValidationError.tooManyBlocks) {
            try workout.setBlocks(blocks(count: 7))
        }
        #expect(workout == original)
    }

    @Test func decodingRejectsMoreThanSixBlocks() throws {
        let workout = try PyramidWorkout(name: "Valid", blocks: blocks(count: 6))
        let data = try JSONEncoder().encode(workout)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var encodedBlocks = try #require(json["blocks"] as? [[String: Any]])
        encodedBlocks.append(encodedBlocks[0])
        json["blocks"] = encodedBlocks
        let invalidData = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PyramidWorkout.self, from: invalidData)
        }
    }

    @Test func standardTemplatesAreDistinctAndValid() {
        let templates = PyramidWorkout.standardTemplates
        #expect(templates.map(\.name) == [
            "Easy Recovery", "Gentle Fartlek",
            "Zone 2 Low Aerobic", "VO₂ Max Intervals",
            "Flat Fartlek", "Classic Pyramid", "Staircase", "Threshold Waves",
            "Zone 4 High Aerobic"
        ])
        #expect(Set(templates.map(\.id)).count == templates.count)
        #expect(PyramidWorkout.flatFartlek == templates[4])
        #expect(PyramidWorkout.flatFartlek.blocks.count == 1)
        #expect(PyramidWorkout.flatFartlek.blocks[0].iterations == 8)
        #expect(PyramidWorkout.flatFartlek.blocks[0].lowerHR == 70)
        #expect(PyramidWorkout.flatFartlek.blocks[0].upperHR == 80)
        for template in templates {
            #expect(template.isBuiltIn)
            #expect(!template.blocks.isEmpty)
            #expect(template.blocks.count <= PyramidWorkout.maximumBlockCount)
            #expect(template.warmupSeconds == 600)
            #expect(!template.isFavorite)
            #expect(Set(template.blocks.map(\.id)).count == template.blocks.count)
            for block in template.blocks {
                #expect(block.iterations > 0)
                #expect(block.lowerHR < block.upperHR)
                #expect((0...100).contains(block.lowerHR))
                #expect((0...100).contains(block.upperHR))
            }
        }
    }

    @Test func approachablePresetsUseIntendedTargets() throws {
        let recovery = PyramidWorkout.easyRecovery
        #expect(recovery.mode == .stayInRange)
        #expect(recovery.blocks.count == 1)
        let range = try #require(recovery.blocks.first)
        #expect(range.iterations == 1)
        #expect(range.lowerHR == 50)
        #expect(range.upperHR == 60)
        for percent in range.lowerHR..<range.upperHR {
            #expect(HeartRateZone.zone(forPercent: percent) == .moderate)
        }

        let gentle = PyramidWorkout.gentleFartlek
        #expect(gentle.mode == .intervals)
        #expect(gentle.blocks.count == 1)
        let interval = try #require(gentle.blocks.first)
        #expect(interval.iterations == 4)
        #expect(interval.lowerHR == 60)
        #expect(interval.upperHR == 75)
        let flat = try #require(PyramidWorkout.flatFartlek.blocks.first)
        #expect(interval.iterations < flat.iterations)
        #expect(interval.lowerHR < flat.lowerHR)
        #expect(interval.upperHR < flat.upperHR)
    }

    @Test func trainingPresetsUseIntendedTargets() {
        let vo2 = PyramidWorkout.vo2MaxIntervals.blocks[0]
        #expect(PyramidWorkout.vo2MaxIntervals.mode == .intervals)
        #expect(vo2.iterations == 4)
        #expect(vo2.lowerHR == 65)
        #expect(vo2.upperHR == 92)
        #expect(HeartRateZone.zone(forPercent: vo2.upperHR) == .vo2Max)

        let low = PyramidWorkout.zone2LowAerobic.blocks[0]
        #expect(PyramidWorkout.zone2LowAerobic.mode == .stayInRange)
        #expect(low.iterations == 1)
        #expect(low.lowerHR == 60)
        #expect(low.upperHR == 70)
        for percent in low.lowerHR..<low.upperHR {
            #expect(HeartRateZone.zone(forPercent: percent) == .weightControl)
        }

        let high = PyramidWorkout.zone4HighAerobic.blocks[0]
        #expect(PyramidWorkout.zone4HighAerobic.mode == .stayInRange)
        #expect(high.iterations == 1)
        #expect(high.lowerHR == 80)
        #expect(high.upperHR == 90)
        for percent in high.lowerHR..<high.upperHR {
            #expect(HeartRateZone.zone(forPercent: percent) == .anaerobic)
        }
    }

    @Test(arguments: [PyramidWorkout.vo2MaxIntervals, .gentleFartlek])
    func trainingPresetsRoundTripAndComplete(workout: PyramidWorkout) throws {
        let decoded = try JSONDecoder().decode(PyramidWorkout.self, from: JSONEncoder().encode(workout))
        #expect(decoded == workout)
        let session = decoded.asSessionTemplate()
        #expect(session.isBuiltin)
        #expect(session.warmupDurationSeconds == 600)
        #expect(session.blocks.count == 1)
        let block = try #require(session.blocks.first)
        let engine = DefaultSessionEngine()
        engine.reset(session: session)
        let start = Date()
        func consume(_ percent: Int, after seconds: Int) -> [SessionCue] {
            let now = start.addingTimeInterval(Double(seconds))
            return engine.consume(sample: HeartRateSample(bpm: percent, percent: percent, timestamp: now),
                                  settings: .default, now: now)
        }
        #expect(consume(block.lowerTargetPercent, after: 0) == [.warmupStarted(minutes: 10)])
        #expect(consume(block.lowerTargetPercent, after: 600).isEmpty)
        #expect(consume(block.lowerTargetPercent, after: 601) == [
            .speedUp(target: block.upperTargetPercent, repetition: 1, total: block.repetitions,
                     blockIndex: 0, totalBlocks: 1)
        ])
        for lap in 1...block.repetitions {
            #expect(consume(block.upperTargetPercent, after: 601 + lap * 2) == [
                .slowDown(target: block.lowerTargetPercent, repetition: lap, total: block.repetitions,
                          blockIndex: 0, totalBlocks: 1)
            ])
            let recovery = consume(block.lowerTargetPercent, after: 602 + lap * 2)
            if lap == block.repetitions {
                #expect(recovery == [.blockCompleted(blockIndex: 0, totalBlocks: 1), .sessionCompleted])
            } else {
                #expect(recovery == [
                    .lapCompleted(blockIndex: 0, totalBlocks: 1, repetition: lap, total: block.repetitions),
                    .speedUp(target: block.upperTargetPercent, repetition: lap + 1, total: block.repetitions,
                             blockIndex: 0, totalBlocks: 1)
                ])
            }
        }
        #expect(consume(block.upperTargetPercent, after: 700).isEmpty)
    }

    @Test func newCustomPyramidsAreFreshSixBlockDrafts() throws {
        let first = try PyramidWorkout.newCustomPyramid()
        let second = try PyramidWorkout.newCustomPyramid()
        #expect(first.name == "Custom workout")
        #expect(!first.isBuiltIn)
        #expect(first.blocks.count == 6)
        #expect(Set(first.blocks.map(\.id)).count == 6)
        #expect(first.id != second.id)
        #expect(Set(first.blocks.map(\.id)).isDisjoint(with: second.blocks.map(\.id)))
    }

    @Test func customWorkoutMatchingTemplateRemainsCustom() throws {
        let template = PyramidWorkout.classicPyramid
        let custom = try PyramidWorkout(
            name: template.name,
            warmupSeconds: template.warmupSeconds,
            blocks: template.blocks
        )
        let data = try JSONEncoder().encode(custom)
        let decoded = try JSONDecoder().decode(PyramidWorkout.self, from: data)
        #expect(!decoded.isBuiltIn)
    }

    @Test(arguments: PyramidWorkout.standardTemplates)
    func legacySeededTemplatesAreRecognizedRegardlessOfUUID(template: PyramidWorkout) throws {
        let data = try JSONEncoder().encode(template)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "isBuiltIn")
        json["id"] = UUID().uuidString
        let legacyData = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(PyramidWorkout.self, from: legacyData)
        #expect(decoded.isBuiltIn)
        #expect(decoded.id != template.id)
        #expect(decoded.name == template.name)
    }

    @Test func legacyCustomWorkoutRemainsCustom() throws {
        let custom = try PyramidWorkout(name: "My old workout", blocks: blocks(count: 2))
        let data = try JSONEncoder().encode(custom)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "isBuiltIn")
        let legacyData = try JSONSerialization.data(withJSONObject: json)
        #expect(try JSONDecoder().decode(PyramidWorkout.self, from: legacyData) == custom)
    }
}
