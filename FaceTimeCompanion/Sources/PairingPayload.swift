import Foundation

struct PairingPayload: Decodable {
    let baseURL: URL
    let token: String
    let fingerprint: String
    enum CodingKeys: String, CodingKey {
        case baseURL = "baseUrl"
        case token
        case fingerprint
    }
}

struct IncomingCallCommand: Decodable {
    let type: String
    let kind: String
    let address: String
}