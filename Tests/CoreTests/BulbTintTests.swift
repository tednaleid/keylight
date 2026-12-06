// ABOUTME: Tests for the color and ray strength of the menubar bulb
// ABOUTME: at a given temperature and brightness.

import Testing

@Suite("BulbTint")
struct BulbTintTests {
    private func rgb(_ kelvin: Int) -> [Int] {
        let tint = BulbTint(brightness: 100, kelvin: kelvin)
        return [tint.red, tint.green, tint.blue]
    }

    @Test("the warmest temperature is amber, 4000K is warm white, the coolest is blue")
    func stops() {
        #expect(rgb(2900) == [255, 160, 50])
        #expect(rgb(4000) == [255, 240, 215])
        #expect(rgb(7000) == [140, 190, 255])
    }

    @Test("temperatures between the stops blend the colors on either side")
    func blends() {
        #expect(rgb(3450) == [255, 200, 133])
        #expect(rgb(5500) == [198, 215, 235])
    }

    @Test("temperatures a light cannot reach use the nearest end of the scale")
    func outOfRange() {
        #expect(rgb(2000) == rgb(2900))
        #expect(rgb(9000) == rgb(7000))
    }

    @Test("the rays grow stronger in four steps as brightness rises")
    func rays() {
        let strengths = [0, 7, 14, 15, 23, 39, 40, 50, 74, 75, 100].map {
            BulbTint(brightness: $0, kelvin: 3000).rays
        }
        #expect(strengths == [
            .faint, .faint, .faint, .regular, .regular, .regular, .bold, .bold, .bold, .heavy, .heavy
        ])
    }
}
