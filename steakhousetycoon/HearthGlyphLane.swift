import Foundation

enum HearthGlyphLane {
    static func fromBytes(_ bytes: [UInt8]) -> String {
        String(bytes: bytes, encoding: .utf8) ?? ""
    }

    static func fromBits(_ bits: [UInt8]) -> String {
        var bytes: [UInt8] = []
        var index = 0
        while index + 7 < bits.count {
            var value: UInt8 = 0
            for offset in 0..<8 {
                value = (value << 1) | (bits[index + offset] & 1)
            }
            bytes.append(value)
            index += 8
        }
        return fromBytes(bytes)
    }

    static func joinBytes(_ parts: [[UInt8]]) -> String {
        fromBytes(parts.flatMap { $0 })
    }

    static func joinBits(_ parts: [[UInt8]]) -> String {
        fromBits(parts.flatMap { $0 })
    }
}
