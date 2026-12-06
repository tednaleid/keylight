// ABOUTME: Talks to Elgato Key Lights over their plain HTTP interface.
// ABOUTME: Implements the LightClient port with URLSession.

import Foundation

struct HTTPLightClient: LightClient {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    enum Failure: Error {
        case badAddress(String)
        case status(Int)
    }

    static let timeout: TimeInterval = 3

    private let transport: Transport

    init(transport: @escaping Transport) {
        self.transport = transport
    }

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = Self.timeout
        configuration.timeoutIntervalForResource = Self.timeout
        let session = URLSession(configuration: configuration)
        self.init { try await session.data(for: $0) }
    }

    func read(_ light: LightConfig) async throws -> LightSetting {
        try ElgatoWire.setting(from: try await send("GET", "lights", to: light))
    }

    func write(_ setting: LightSetting, to light: LightConfig) async throws -> LightSetting {
        let answer = try await send("PUT", "lights", body: try ElgatoWire.body(for: setting), to: light)
        return try ElgatoWire.setting(from: answer)
    }

    func wifiSignal(_ light: LightConfig) async throws -> Int {
        try ElgatoWire.wifiSignal(from: try await send("GET", "accessory-info", to: light))
    }

    func writePowerOn(_ setting: LightSetting, to light: LightConfig) async throws {
        let current = try await send("GET", "lights/settings", to: light)
        let body = try ElgatoWire.settingsBody(from: current, powerOn: setting)
        _ = try await send("PUT", "lights/settings", body: body, to: light)
    }

    private func send(_ method: String, _ path: String, body: Data? = nil, to light: LightConfig) async throws -> Data {
        guard let url = URL(string: "http://\(light.host):\(light.port)/elgato/\(path)") else {
            throw Failure.badAddress(light.host)
        }
        var request = URLRequest(url: url, timeoutInterval: Self.timeout)
        request.httpMethod = method
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await transport(request)
        if let status = (response as? HTTPURLResponse)?.statusCode, !(200..<300).contains(status) {
            throw Failure.status(status)
        }
        return data
    }
}
