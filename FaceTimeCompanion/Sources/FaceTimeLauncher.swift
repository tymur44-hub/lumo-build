import Foundation
import UIKit

@MainActor
enum FaceTimeLauncher {
    @discardableResult
    static func open(address: String, kind: String) -> Bool {
        let value = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return false }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-.() @_")
        guard value.rangeOfCharacter(from: allowed.inverted) == nil else { return false }
        let scheme = kind == "audio" ? "facetime-audio" : "facetime"
        guard let url = URL(string: "\(scheme)://\(value)") else { return false }
        UIApplication.shared.open(url, options: [:])
        return true
    }
}