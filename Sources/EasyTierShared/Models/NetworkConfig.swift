import Foundation
import SystemConfiguration

public struct NetworkConfig: Codable, Equatable, Identifiable, Sendable {
    public static let defaultMTU = 1_380
    public static var defaultHostname: String {
        if let localHostname = SCDynamicStoreCopyLocalHostName(nil) as String?,
           !localHostname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return localHostname
        }

        let systemHostname = ProcessInfo.processInfo.hostName
            .split(separator: ".", maxSplits: 1)
            .first
            .map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return systemHostname?.nilIfEmpty ?? "localhost"
    }

    public var id: String { instance_id }

    public var instance_id: String
    public var dhcp: Bool
    public var dhcpv6: Bool?
    public var secure_mode: SecureModeSettings?
    public var peer_public_keys: [String: String]?
    public var virtual_ipv4: String
    public var network_length: Int
    public var hostname: String?
    public var network_name: String
    public var network_secret: String?
    public var credential_file: String?
    public var networking_method: NetworkingMethod
    public var public_server_url: String
    public var peer_urls: [String]
    public var proxy_cidrs: [String]
    public var enable_vpn_portal: Bool
    public var vpn_portal_listen_port: Int
    public var vpn_portal_client_network_addr: String
    public var vpn_portal_client_network_len: Int
    public var advanced_settings: Bool
    public var listener_urls: [String]
    public var latency_first: Bool
    public var dev_name: String
    public var use_smoltcp: Bool?
    public var disable_ipv6: Bool?
    public var ipv6_public_addr_auto: Bool?
    public var enable_kcp_proxy: Bool?
    public var disable_kcp_input: Bool?
    public var enable_quic_proxy: Bool?
    public var disable_quic_input: Bool?
    public var disable_p2p: Bool?
    public var p2p_only: Bool?
    public var lazy_p2p: Bool?
    public var bind_device: Bool?
    public var no_tun: Bool?
    /// True unless the config opts out of a TUN interface via `no_tun = true`.
    /// Runtime execution is always helper-backed; this only controls readiness
    /// rules and whether EasyTier creates a TUN interface.
    public var requiresTUN: Bool { no_tun != true }
    public var enable_exit_node: Bool?
    public var relay_all_peer_rpc: Bool?
    public var need_p2p: Bool?
    public var multi_thread: Bool?
    public var proxy_forward_by_system: Bool?
    public var disable_encryption: Bool?
    public var disable_tcp_hole_punching: Bool?
    public var disable_udp_hole_punching: Bool?
    public var disable_upnp: Bool?
    public var enable_udp_broadcast_relay: Bool?
    public var disable_sym_hole_punching: Bool?
    public var enable_relay_network_whitelist: Bool?
    public var relay_network_whitelist: [String]
    public var enable_manual_routes: Bool
    public var routes: [String]
    public var exit_nodes: [String]
    public var enable_socks5: Bool?
    public var socks5_port: Int
    public var mtu: Int?
    public var instance_recv_bps_limit: Int?
    public var mapped_listeners: [String]
    public var enable_magic_dns: Bool?
    public var enable_private_mode: Bool?
    public var port_forwards: [PortForwardConfig]

    public init(
        instance_id: String = UUID().uuidString.lowercased(),
        dhcp: Bool = true,
        virtual_ipv4: String = "",
        network_length: Int = 24,
        hostname: String? = Self.defaultHostname,
        network_name: String = "easytier",
        network_secret: String? = "",
        credential_file: String? = "",
        networking_method: NetworkingMethod = .manual,
        public_server_url: String = "",
        peer_urls: [String] = [],
        proxy_cidrs: [String] = [],
        enable_vpn_portal: Bool = false,
        vpn_portal_listen_port: Int = 22_022,
        vpn_portal_client_network_addr: String = "",
        vpn_portal_client_network_len: Int = 24,
        advanced_settings: Bool = false,
        listener_urls: [String] = ["tcp://0.0.0.0:11010", "udp://0.0.0.0:11010", "wg://0.0.0.0:11011"],
        latency_first: Bool = false,
        dev_name: String = "",
        use_smoltcp: Bool? = false,
        disable_ipv6: Bool? = false,
        ipv6_public_addr_auto: Bool? = false,
        enable_kcp_proxy: Bool? = false,
        disable_kcp_input: Bool? = false,
        enable_quic_proxy: Bool? = false,
        disable_quic_input: Bool? = false,
        disable_p2p: Bool? = false,
        p2p_only: Bool? = false,
        lazy_p2p: Bool? = false,
        bind_device: Bool? = true,
        no_tun: Bool? = false,
        enable_exit_node: Bool? = false,
        relay_all_peer_rpc: Bool? = false,
        need_p2p: Bool? = false,
        multi_thread: Bool? = true,
        proxy_forward_by_system: Bool? = false,
        disable_encryption: Bool? = false,
        disable_tcp_hole_punching: Bool? = false,
        disable_udp_hole_punching: Bool? = false,
        disable_upnp: Bool? = false,
        enable_udp_broadcast_relay: Bool? = false,
        disable_sym_hole_punching: Bool? = false,
        enable_relay_network_whitelist: Bool? = false,
        relay_network_whitelist: [String] = [],
        enable_manual_routes: Bool = false,
        routes: [String] = [],
        exit_nodes: [String] = [],
        enable_socks5: Bool? = false,
        socks5_port: Int = 1_080,
        mtu: Int? = Self.defaultMTU,
        instance_recv_bps_limit: Int? = nil,
        mapped_listeners: [String] = [],
        enable_magic_dns: Bool? = false,
        enable_private_mode: Bool? = false,
        port_forwards: [PortForwardConfig] = []
    ) {
        self.instance_id = instance_id
        self.dhcp = dhcp
        self.virtual_ipv4 = virtual_ipv4
        self.network_length = network_length
        self.hostname = hostname
        self.network_name = network_name
        self.network_secret = network_secret
        self.credential_file = credential_file
        self.networking_method = networking_method
        self.public_server_url = public_server_url
        self.peer_urls = peer_urls
        self.proxy_cidrs = proxy_cidrs
        self.enable_vpn_portal = enable_vpn_portal
        self.vpn_portal_listen_port = vpn_portal_listen_port
        self.vpn_portal_client_network_addr = vpn_portal_client_network_addr
        self.vpn_portal_client_network_len = vpn_portal_client_network_len
        self.advanced_settings = advanced_settings
        self.listener_urls = listener_urls
        self.latency_first = latency_first
        self.dev_name = dev_name
        self.use_smoltcp = use_smoltcp
        self.disable_ipv6 = disable_ipv6
        self.ipv6_public_addr_auto = ipv6_public_addr_auto
        self.enable_kcp_proxy = enable_kcp_proxy
        self.disable_kcp_input = disable_kcp_input
        self.enable_quic_proxy = enable_quic_proxy
        self.disable_quic_input = disable_quic_input
        self.disable_p2p = disable_p2p
        self.p2p_only = p2p_only
        self.lazy_p2p = lazy_p2p
        self.bind_device = bind_device
        self.no_tun = no_tun
        self.enable_exit_node = enable_exit_node
        self.relay_all_peer_rpc = relay_all_peer_rpc
        self.need_p2p = need_p2p
        self.multi_thread = multi_thread
        self.proxy_forward_by_system = proxy_forward_by_system
        self.disable_encryption = disable_encryption
        self.disable_tcp_hole_punching = disable_tcp_hole_punching
        self.disable_udp_hole_punching = disable_udp_hole_punching
        self.disable_upnp = disable_upnp
        self.enable_udp_broadcast_relay = enable_udp_broadcast_relay
        self.disable_sym_hole_punching = disable_sym_hole_punching
        self.enable_relay_network_whitelist = enable_relay_network_whitelist
        self.relay_network_whitelist = relay_network_whitelist
        self.enable_manual_routes = enable_manual_routes
        self.routes = routes
        self.exit_nodes = exit_nodes
        self.enable_socks5 = enable_socks5
        self.socks5_port = socks5_port
        self.mtu = mtu
        self.instance_recv_bps_limit = instance_recv_bps_limit
        self.mapped_listeners = mapped_listeners
        self.enable_magic_dns = enable_magic_dns
        self.enable_private_mode = enable_private_mode
        self.port_forwards = port_forwards
    }

    public func normalized() -> NetworkConfig {
        var copy = self
        copy.peer_urls = peer_urls.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let publicServerURL = public_server_url.trimmingCharacters(in: .whitespacesAndNewlines)

        switch networking_method {
        case .publicServer:
            copy.peer_urls = publicServerURL.isEmpty ? [] : [publicServerURL]
        case .manual:
            break
        case .standalone:
            copy.peer_urls = []
        }

        copy.networking_method = .manual
        copy.public_server_url = ""
        return copy
    }
}

public extension NetworkConfig {
    var expectsRemotePeerConnection: Bool {
        switch networking_method {
        case .standalone:
            return false
        case .publicServer:
            return !public_server_url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .manual:
            return peer_urls.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
    }
}
