// EasyTier 2.7 uses protobuf JSON names for enums and decimal strings for 64-bit
// integers. Swift's synthesized Encodable still writes the numeric representations.
extension StunInfo {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        udp_nat_type = values.natType(forKey: .udp_nat_type)
        tcp_nat_type = values.natType(forKey: .tcp_nat_type)
        last_update_time = values.protobufInteger(Int64.self, forKey: .last_update_time)
    }
}

extension PeerConnStats {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        rx_bytes = values.protobufInteger(Int.self, forKey: .rx_bytes)
        tx_bytes = values.protobufInteger(Int.self, forKey: .tx_bytes)
        rx_packets = values.protobufInteger(Int.self, forKey: .rx_packets)
        tx_packets = values.protobufInteger(Int.self, forKey: .tx_packets)
        latency_us = values.protobufInteger(Int.self, forKey: .latency_us)
    }
}

// Isolate failures in runtime telemetry. Config import and lifecycle fields use strict decoding.
private struct RuntimeElement<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) {
        value = try? Value(from: decoder)
    }
}

extension KeyedDecodingContainer {
    func runtimeList<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> [T]? {
        try decodeIfPresent([RuntimeElement<T>].self, forKey: key)?.compactMap(\.value)
    }

    fileprivate func protobufInteger<T: FixedWidthInteger & Decodable>(_ type: T.Type, forKey key: Key) -> T? {
        let value = (try? decode(type, forKey: key)) ?? (try? decode(String.self, forKey: key)).flatMap { T($0) }
        guard let value, value >= 0 else { return nil }
        return value
    }

    fileprivate func natType(forKey key: Key) -> Int? {
        guard let name = try? decode(String.self, forKey: key) else {
            return try? decode(Int.self, forKey: key)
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
            return nil
        }
    }
}

extension IPv4InetValue {
    static func validAddress(_ text: String) -> String? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2 else { return nil }
        let octets = parts[0].split(separator: ".", omittingEmptySubsequences: false)
        guard octets.count == 4, octets.allSatisfy({ UInt8($0) != nil }) else { return nil }
        if parts.count == 2 {
            guard let prefix = UInt8(parts[1]), prefix <= 32 else { return nil }
        }
        return text
    }
}

extension NodeInfo {
    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        ipv4_addr = (try? fields.decodeIfPresent(String.self, forKey: .ipv4_addr)).flatMap(IPv4InetValue.validAddress)
        virtual_ipv4 = try? fields.decodeIfPresent(IPv4InetValue.self, forKey: .virtual_ipv4)
        // A missing address is expected during DHCP. A malformed value is unavailable, not pending.
        if virtual_ipv4?.displayString.nilIfEmpty == nil, ipv4_addr == nil {
            malformedIPv4 = [CodingKeys.virtual_ipv4, .ipv4_addr].contains {
                fields.contains($0) && (try? fields.decodeNil(forKey: $0)) == false
            }
        }
        hostname = try? fields.decodeIfPresent(String.self, forKey: .hostname)
        version = try? fields.decodeIfPresent(String.self, forKey: .version)
        peer_id = try? Int(fields.decode(UInt32.self, forKey: .peer_id))
        listeners = try? fields.runtimeList(URLValue.self, forKey: .listeners)
        stun_info = try? fields.decodeIfPresent(StunInfo.self, forKey: .stun_info)
        vpn_portal_cfg = try? fields.decodeIfPresent(String.self, forKey: .vpn_portal_cfg)
        feature_flag = try? fields.decodeIfPresent(PeerFeatureFlag.self, forKey: .feature_flag)
    }
}

extension PeerConnInfo {
    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        conn_id = try? fields.decodeIfPresent(String.self, forKey: .conn_id)
        my_peer_id = try? fields.decodeIfPresent(Int.self, forKey: .my_peer_id)
        is_client = try? fields.decodeIfPresent(Bool.self, forKey: .is_client)
        peer_id = try? fields.decodeIfPresent(Int.self, forKey: .peer_id)
        features = try? fields.runtimeList(String.self, forKey: .features)
        tunnel = try? fields.decodeIfPresent(TunnelInfo.self, forKey: .tunnel)
        stats = try? fields.decodeIfPresent(PeerConnStats.self, forKey: .stats)
        let loss = (try? fields.decodeIfPresent(Double.self, forKey: .loss_rate))
            ?? (try? fields.decodeIfPresent(String.self, forKey: .loss_rate)).flatMap(Double.init)
        loss_rate = loss.flatMap { (0...1).contains($0) ? $0 : nil }
    }
}

extension TunnelInfo {
    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        tunnel_type = try? fields.decodeIfPresent(String.self, forKey: .tunnel_type)
        local_addr = try? fields.decodeIfPresent(URLValue.self, forKey: .local_addr)
        remote_addr = try? fields.decodeIfPresent(URLValue.self, forKey: .remote_addr)
    }
}

extension PeerRoutePair {
    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        route = try? fields.decodeIfPresent(Route.self, forKey: .route)
        peer = try? fields.decodeIfPresent(PeerInfo.self, forKey: .peer)
        guard route?.peer_id != nil || peer?.peer_id != nil else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Missing peer ID"))
        }
    }
}
