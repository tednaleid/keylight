// ABOUTME: The color of the menubar bulb for a temperature, and how strong
// ABOUTME: its rays are for a brightness.

struct BulbTint: Equatable, Sendable {
    enum Rays: Equatable, Sendable {
        case faint
        case regular
        case bold
        case heavy
    }

    /// Color components from 0 to 255.
    let red: Int
    let green: Int
    let blue: Int
    let rays: Rays

    private static let warm = [255.0, 160, 50]
    private static let neutral = [255.0, 240, 215]
    private static let cool = [140.0, 190, 255]
    /// The temperature shown as warm white. Lower blends toward amber, higher toward blue.
    private static let neutralKelvin = 4000

    init(brightness: Int, kelvin: Int) {
        let range = LightSetting.kelvinRange
        let kelvin = kelvin.clamped(to: range)
        let (from, to, fraction) = kelvin < Self.neutralKelvin
            ? (Self.warm, Self.neutral,
               Double(kelvin - range.lowerBound) / Double(Self.neutralKelvin - range.lowerBound))
            : (Self.neutral, Self.cool,
               Double(kelvin - Self.neutralKelvin) / Double(range.upperBound - Self.neutralKelvin))
        let blend = zip(from, to).map { Int(($0 + ($1 - $0) * fraction).rounded()) }
        red = blend[0]
        green = blend[1]
        blue = blend[2]
        rays = switch brightness {
        case ..<15: .faint
        case ..<40: .regular
        case ..<75: .bold
        default: .heavy
        }
    }
}
