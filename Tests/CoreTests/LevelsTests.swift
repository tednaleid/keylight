// ABOUTME: Tests for Levels, the configured list of choices for
// ABOUTME: brightness or temperature, and stepping between them.

import Testing

@Suite("Levels")
struct LevelsTests {
    let levels = Levels(values: [50, 7, 100, 23], defaultValue: 23)

    @Test("values are kept in ascending order")
    func sorted() {
        #expect(levels.values == [7, 23, 50, 100])
    }

    @Test("above a level is the next level")
    func aboveLevel() {
        #expect(levels.above(23) == 50)
    }

    @Test("above a value between levels is the next level up")
    func aboveBetween() {
        #expect(levels.above(40) == 50)
    }

    @Test("above the highest level stays put")
    func aboveTop() {
        #expect(levels.above(100) == 100)
    }

    @Test("below a value between levels is the next level down")
    func belowBetween() {
        #expect(levels.below(40) == 23)
    }

    @Test("below the lowest level stays put")
    func belowBottom() {
        #expect(levels.below(7) == 7)
        #expect(levels.below(3) == 3)
    }
}
