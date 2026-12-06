// ABOUTME: Tests for the HTTP light client: which requests it sends to a
// ABOUTME: light and how it treats answers and failures.

import Foundation
import Testing

@Suite("HTTPLightClient")
struct HTTPLightClientTests {
    let light = LightConfig(name: "left", host: "192.0.2.1")
    let stored = Data(#"{"numberOfLights":1,"lights":[{"on":1,"brightness":23,"temperature":333}]}"#.utf8)

    private func answer(_ request: URLRequest, status: Int = 200, _ body: Data) throws -> (Data, URLResponse) {
        let url = try #require(request.url)
        let response = try #require(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
        return (body, response)
    }

    @Test("read gets the light's state from its configured address")
    func read() async throws {
        let requests = Recorder()
        let client = HTTPLightClient { request in
            requests.record(request)
            return try answer(request, stored)
        }
        let setting = try await client.read(light)

        #expect(setting == LightSetting(on: true, brightness: 23, mireds: 333))
        #expect(requests.all.map(\.url?.absoluteString) == ["http://192.0.2.1:9123/elgato/lights"])
        #expect(requests.all.first?.httpMethod == "GET")
    }

    @Test("write puts the whole setting and returns what the light answers")
    func write() async throws {
        let requests = Recorder()
        let client = HTTPLightClient { request in
            requests.record(request)
            return try answer(request, request.httpBody ?? Data())
        }
        let wanted = LightSetting(on: true, brightness: 100, mireds: 250)
        let answered = try await client.write(wanted, to: light)

        let sent = try #require(requests.all.first)
        #expect(answered == wanted)
        #expect(sent.httpMethod == "PUT")
        #expect(sent.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(try ElgatoWire.setting(from: sent.httpBody ?? Data()) == wanted)
    }

    @Test("an error status is a failure")
    func errorStatus() async throws {
        let client = HTTPLightClient { request in try answer(request, status: 500, Data()) }
        await #expect(throws: HTTPLightClient.Failure.self) { try await client.read(light) }
    }

    @Test("a transport failure is passed on")
    func transportFailure() async throws {
        let client = HTTPLightClient { _ in throw URLError(.timedOut) }
        await #expect(throws: URLError.self) { try await client.read(light) }
    }

    @Test("power-on values are merged into the light's settings and written back")
    func powerOn() async throws {
        let requests = Recorder()
        let client = HTTPLightClient { request in
            requests.record(request)
            let current = Data(#"{"powerOnBehavior":1,"powerOnBrightness":20,"powerOnTemperature":213}"#.utf8)
            return try answer(request, request.httpMethod == "GET" ? current : Data())
        }
        try await client.writePowerOn(LightSetting(on: true, brightness: 23, mireds: 333), to: light)

        #expect(requests.all.map(\.httpMethod) == ["GET", "PUT"])
        #expect(requests.all.map(\.url?.path) == ["/elgato/lights/settings", "/elgato/lights/settings"])
        let sent = try #require(requests.all.last?.httpBody)
        let json = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Int])
        #expect(json["powerOnBrightness"] == 23)
        #expect(json["powerOnTemperature"] == 333)
    }
}

final class Recorder: @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [URLRequest] = []

    var all: [URLRequest] { lock.withLock { requests } }

    func record(_ request: URLRequest) {
        lock.withLock { requests.append(request) }
    }
}
