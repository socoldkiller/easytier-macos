import Foundation

struct EasyTierProtobufUUID: Decodable, Sendable {
    let part1: UInt32
    let part2: UInt32
    let part3: UInt32
    let part4: UInt32

    private enum CodingKeys: String, CodingKey {
        case part1, part2, part3, part4
    }

    init(from decoder: Decoder) throws {
        // Protobuf JSON omits zero-valued uint32 fields, including all four for a nil UUID.
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        part1 = try fields.decodeIfPresent(UInt32.self, forKey: .part1) ?? 0
        part2 = try fields.decodeIfPresent(UInt32.self, forKey: .part2) ?? 0
        part3 = try fields.decodeIfPresent(UInt32.self, forKey: .part3) ?? 0
        part4 = try fields.decodeIfPresent(UInt32.self, forKey: .part4) ?? 0
    }

    var stringValue: String {
        let bytes = (
            UInt8(truncatingIfNeeded: part1 >> 24),
            UInt8(truncatingIfNeeded: part1 >> 16),
            UInt8(truncatingIfNeeded: part1 >> 8),
            UInt8(truncatingIfNeeded: part1),
            UInt8(truncatingIfNeeded: part2 >> 24),
            UInt8(truncatingIfNeeded: part2 >> 16),
            UInt8(truncatingIfNeeded: part2 >> 8),
            UInt8(truncatingIfNeeded: part2),
            UInt8(truncatingIfNeeded: part3 >> 24),
            UInt8(truncatingIfNeeded: part3 >> 16),
            UInt8(truncatingIfNeeded: part3 >> 8),
            UInt8(truncatingIfNeeded: part3),
            UInt8(truncatingIfNeeded: part4 >> 24),
            UInt8(truncatingIfNeeded: part4 >> 16),
            UInt8(truncatingIfNeeded: part4 >> 8),
            UInt8(truncatingIfNeeded: part4)
        )
        return UUID(uuid: bytes).uuidString.lowercased()
    }
}
