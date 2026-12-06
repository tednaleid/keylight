// ABOUTME: The values one light stores: on/off, brightness percent, and
// ABOUTME: color temperature in mireds, plus the ranges a light supports.

struct LightSetting: Equatable, Sendable {
    static let brightnessRange = 0...100
    static let kelvinRange = 2900...7000
    static let miredsRange = 143...344

    var on: Bool
    var brightness: Int
    var mireds: Int

    /// The temperature in Kelvin, rounded to the nearest 50 for display.
    var kelvin: Int {
        Int((1_000_000.0 / Double(mireds) / 50).rounded()) * 50
    }
}

extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
