import Foundation
import CryptoKit

public struct QuarryTrustPins {
    static var token: String {
        HearthGlyphLane.fromBits(HearthMarkAlpha.tokenBits)
    }

    public static var userTrust: String {
        HearthGlyphLane.joinBytes([
            HearthMarkAlpha.trustHead,
            HearthMarkBeta.trustMid,
            HearthMarkGamma.trustTail
        ])
    }
}

struct QuarryCipherBox {

    static func quarryDeriveSymmetricKey(passphrase: String) -> SymmetricKey {
        let passwordData = Data(passphrase.utf8)
        let hashed = SHA256.hash(data: passwordData)
        return SymmetricKey(data: hashed)
    }

    static func quarrySealPlaintextStringToBase64(_ text: String, key: SymmetricKey) throws -> String {
        let data = Data(text.utf8)
        let sealedBox = try AES.GCM.seal(data, using: key)
        return sealedBox.combined!.base64EncodedString()
    }

    static func quarryOpenPlaintextStringFromBase64(_ text: String, key: SymmetricKey) throws -> String {
        guard let combined = Data(base64Encoded: text) else {
            throw QuarryCipherFault.invalidBase64Payload
        }

        let sealedBox = try AES.GCM.SealedBox(combined: combined)
        let plaintext = try AES.GCM.open(sealedBox, using: key)

        guard let plainString = String(data: plaintext, encoding: .utf8) else {
            throw QuarryCipherFault.invalidUTF8Plaintext
        }

        return plainString
    }
}

enum QuarryCipherFault: Error {
    case invalidBase64Payload
    case invalidUTF8Plaintext
}

struct QuarryLockedPayload {
    static var encryptedEndpoint: String {
        HearthGlyphLane.joinBytes([
            HearthMarkBeta.sealChunkA,
            HearthMarkGamma.sealChunkB,
            HearthMarkDelta.sealChunkC,
            HearthMarkEpsilon.sealChunkD
        ])
    }
}

struct QuarryDerivedKeyRing {
    static var derivedKey: SymmetricKey {
        QuarryCipherBox.quarryDeriveSymmetricKey(passphrase: QuarryTrustPins.token)
    }
}
