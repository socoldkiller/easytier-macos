// EasyTier 2.7 uses protobuf JSON names for enums and decimal strings for 64-bit
// integers. Swift's synthesized Encodable still writes the numeric representations.
extension StunInfo {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        udp_nat_type = try values.natType(forKey: .udp_nat_type)
        tcp_nat_type = try values.natType(forKey: .tcp_nat_type)
        last_update_time = try values.protobufInteger(Int64.self, forKey: .last_update_time)
    }
}

extension PeerConnStats {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        rx_bytes = try values.protobufInteger(Int.self, forKey: .rx_bytes)
        tx_bytes = try values.protobufInteger(Int.self, forKey: .tx_bytes)
        rx_packets = try values.protobufInteger(Int.self, forKey: .rx_packets)
        tx_packets = try values.protobufInteger(Int.self, forKey: .tx_packets)
        latency_us = try values.protobufInteger(Int.self, forKey: .latency_us)
    }
}

private extension KeyedDecodingContainer {
    func protobufInteger<T: FixedWidthInteger & Decodable>(_ type: T.Type, forKey key: Key) throws -> T? {
        guard let text = try? decode(String.self, forKey: key) else {
            return try decodeIfPresent(type, forKey: key)
        }
        guard let value = T(text) else {
            throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "Invalid protobuf integer")
        }
        return value
    }

    func natType(forKey key: Key) throws -> Int? {
        guard let name = try? decode(String.self, forKey: key) else {
            return try decodeIfPresent(Int.self, forKey: key)
        }
        // common.NatType in easytier-proto/proto/common.proto
        switch name {
        case "Unknown": return 0
        case "OpenInternet": return 1
        case "NoPAT": return 2
        case "FullCone": return 3
        case "Restricted": return 4
        case "PortRestricted": return 5
        case "Symmetric": return 6
        case "SymUdpFirewall": return 7
        case "SymmetricEasyInc": return 8
        case "SymmetricEasyDec": return 9
        default:
            throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "Unknown EasyTier NAT type")
        }
    }
}
