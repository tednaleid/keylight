// ABOUTME: A short configured list of choices for brightness or temperature,
// ABOUTME: with one marked as the default, and stepping between them.

struct Levels: Equatable, Sendable {
    let values: [Int]
    let defaultValue: Int

    init(values: [Int], defaultValue: Int) {
        self.values = values.sorted()
        self.defaultValue = defaultValue
    }

    /// The next level above `value`, or `value` itself when there is none.
    func above(_ value: Int) -> Int {
        values.first { $0 > value } ?? value
    }

    /// The next level below `value`, or `value` itself when there is none.
    func below(_ value: Int) -> Int {
        values.last { $0 < value } ?? value
    }
}
