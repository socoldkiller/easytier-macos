import Foundation
import Testing
@testable import EasyTierShared

@Test func runtimeInfoDerivesLocalAndPeerMembers() throws {
    let json = """
    {
      "dev_name": "utun8",
      "my_node_info": {
        "virtual_ipv4": { "address": { "addr": 168427521 }, "network_length": 24 },
        "hostname": "macbook",
        "version": "2.4.0",
        "peer_id": 100,
        "stun_info": { "udp_nat_type": 1, "tcp_nat_type": 0, "last_update_time": 0 }
      },
      "peer_route_pairs": [
        {
          "route": {
            "peer_id": 200,
            "ipv4_addr": { "address": { "addr": 168427522 }, "network_length": 24 },
            "next_hop_peer_id": 200,
            "cost": 1,
            "hostname": "office-mini",
            "inst_id": "22222222-2222-2222-2222-222222222222",
            "stun_info": { "udp_nat_type": 6, "tcp_nat_type": 0, "last_update_time": 0 },
            "version": "2.4.0"
          },
          "peer": {
            "peer_id": 200,
            "conns": [
              {
                "conn_id": "c1",
                "my_peer_id": 100,
                "is_client": true,
                "peer_id": 200,
                "features": [],
                "tunnel": { "tunnel_type": "tcp", "local_addr": { "url": "tcp://127.0.0.1:11010" }, "remote_addr": { "url": "tcp://example.com:11010" } },
                "stats": { "rx_bytes": 4096, "tx_bytes": 2048, "rx_packets": 4, "tx_packets": 2, "latency_us": 1500 },
                "loss_rate": 0.25
              }
            ]
          }
        }
      ],
      "running": true,
      "instance_id": "11111111-1111-1111-1111-111111111111"
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let members = info.memberStatuses

    #expect(members.count == 2)
    #expect(members[0].isLocal)
    #expect(members[0].instanceID == "11111111-1111-1111-1111-111111111111")
    #expect(members[0].hostname == "macbook")
    #expect(members[0].virtualIPv4 == "10.10.0.1/24")
    #expect(members[0].copyableIPv4Address == "10.10.0.1")
    #expect(members[0].natType == "Open Internet")

    #expect(!members[1].isLocal)
    #expect(members[1].instanceID == "22222222-2222-2222-2222-222222222222")
    #expect(members[1].peerID == "200")
    #expect(members[1].virtualIPv4 == "10.10.0.2/24")
    #expect(members[1].copyableIPv4Address == "10.10.0.2")
    #expect(members[1].routeCost == "P2P")
    #expect(members[1].tunnelProto == "tcp")
    #expect(members[1].latency == "2 ms")
    #expect(members[1].uploadTotal == "2.0 KiB")
    #expect(members[1].downloadTotal == "4.0 KiB")
    #expect(members[1].lossRate == "25%")
    #expect(members[1].natType == "Symmetric")
}

@Test func runtimeInfoReportsLocalOnlyNodeAsFullyConnected() throws {
    let json = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "running": true
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let instance = NetworkInstance(instance_id: "local", name: "local", running: true, detail: info)

    #expect(info.isFullyConnected)
    #expect(instance.isFullyConnected)
    #expect(!info.isFullyConnected(expectRemotePeers: true))
    #expect(!instance.isFullyConnected(expectRemotePeers: true))
}

@Test func runtimeInfoTreatsRemotePeerRoutesWithIPv4AsUsable() throws {
    let waitingJSON = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "hostname": "office-mini", "cost": 1 },
          "peer": { "peer_id": 200, "conns": [] }
        }
      ],
      "running": true
    }
    """
    let usableJSON = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "ipv4_addr": { "address": { "addr": 168427522 },
                     "network_length": 24 }, "hostname": "office-mini", "cost": 2 },
          "peer": { "peer_id": 200, "conns": [] }
        }
      ],
      "running": true
    }
    """
    let routesOnlyJSON = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "routes": [
        { "peer_id": 200, "ipv4_addr": { "address": { "addr": 168427522 }, "network_length": 24 }, "hostname": "office-mini", "cost": 2 }
      ],
      "running": true
    }
    """
    let mixedWithPublicServerJSON = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "hostname": "PublicServer_demo", "cost": 1 },
          "peer": { "peer_id": 200, "conns": [ { "conn_id": "public-server" } ] }
        },
        {
          "route": { "peer_id": 201, "ipv4_addr": { "address": { "addr": 168427522 },
                     "network_length": 24 }, "hostname": "office-mini", "cost": 1 },
          "peer": { "peer_id": 201, "conns": [] }
        }
      ],
      "running": true
    }
    """

    let waiting = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(waitingJSON.utf8))
    let usable = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(usableJSON.utf8))
    let routesOnly = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(routesOnlyJSON.utf8))
    let mixedWithPublicServer = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(mixedWithPublicServerJSON.utf8))

    #expect(!waiting.isFullyConnected)
    #expect(!waiting.isFullyConnected(expectRemotePeers: true))
    #expect(usable.isFullyConnected)
    #expect(usable.isFullyConnected(expectRemotePeers: true))
    #expect(routesOnly.isFullyConnected)
    #expect(routesOnly.isFullyConnected(expectRemotePeers: true))
    #expect(mixedWithPublicServer.isFullyConnected)
    #expect(mixedWithPublicServer.isFullyConnected(expectRemotePeers: true))
}

@Test func runtimeInfoTreatsAnyReachablePublicServerAsFullyConnected() throws {
    let json = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "hostname": "PublicServer_down", "cost": 1 },
          "peer": { "peer_id": 200, "conns": [] }
        },
        {
          "route": {
            "peer_id": 201,
            "hostname": "relay-online",
            "cost": 1,
            "feature_flag": { "is_public_server": true }
          },
          "peer": { "peer_id": 201, "conns": [ { "conn_id": "relay-online" } ] }
        },
        {
          "route": { "peer_id": 202, "hostname": "office-mini", "cost": 2 },
          "peer": { "peer_id": 202, "conns": [] }
        }
      ],
      "running": true
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))

    #expect(info.isFullyConnected)
    #expect(info.isFullyConnected(expectRemotePeers: true))
}

@Test func runtimeInfoRequiresReachablePublicServerWhenPublicServersAreKnown() throws {
    let json = """
    {
      "my_node_info": {
        "hostname": "macbook",
        "peer_id": 100
      },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "hostname": "PublicServer_one", "cost": 1 },
          "peer": { "peer_id": 200, "conns": [] }
        },
        {
          "route": {
            "peer_id": 201,
            "hostname": "relay-two",
            "cost": 1,
            "feature_flag": { "is_public_server": true }
          },
          "peer": { "peer_id": 201, "conns": [] }
        }
      ],
      "running": true
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))

    #expect(!info.isFullyConnected)
    #expect(!info.isFullyConnected(expectRemotePeers: true))
}

@Test func runtimeInfoReadsCurrentApiMemberFields() throws {
    let json = """
    {
      "my_node_info": {
        "ipv4_addr": "10.10.0.1/24",
        "hostname": "public-node",
        "peer_id": 100,
        "feature_flag": { "is_public_server": true }
      },
      "peer_route_pairs": [
        {
          "route": {
            "peer_id": 200,
            "ipv4_addr": { "address": { "addr": 168427522 }, "network_length": 24 },
            "hostname": "remote-public",
            "stun_info": { "udp_nat_type": 3 },
            "feature_flag": { "is_public_server": true }
          },
          "peer": {
            "peer_id": 200,
            "default_conn_id": {
              "part1": 286331153,
              "part2": 572666675,
              "part3": 1145328981,
              "part4": 1717991287
            },
            "conns": [
              { "conn_id": "backup", "loss_rate": 0.8 },
              { "conn_id": "11111111-2222-3333-4444-555566667777", "loss_rate": 0.125 }
            ]
          }
        }
      ]
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let members = info.memberStatuses

    #expect(members[0].virtualIPv4 == "10.10.0.1/24")
    #expect(members[0].isPublicServer)
    #expect(members[1].lossRate == "93%")
    #expect(members[1].natType == "Full Cone")
    #expect(members[1].isPublicServer)
}

@Test func runtimeInfoSkipsRowsWithoutRecognizablePeerIDs() throws {
    let json = """
    {
      "peer_route_pairs": [
        {
          "route": {
            "peerId": 200,
            "ipv4Addr": "10.10.0.2/24",
            "hostname": "PublicServer_demo",
            "stunInfo": { "udpNatType": "Symmetric" }
          },
          "peer": {
            "peerId": 200,
            "conns": [
              { "connId": "a", "lossRate": 0.2 },
              { "connId": "b", "lossRate": 0.1 }
            ]
          }
        }
      ]
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    #expect(info.memberStatuses.isEmpty)
}

@Test func runtimeInfoKeepsMemberWithUnrecognizedNatEnumName() throws {
    let json = """
    {
      "peer_route_pairs": [
        {
          "route": {
            "peer_id": 200,
            "hostname": "remote",
            "stun_info": { "udp_nat_type": "PORT_RESTRICTED" }
          },
          "peer": { "peer_id": 200, "conns": [] }
        }
      ]
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let member = try #require(info.memberStatuses.first)
    #expect(member.natType == "-")
    #expect(member.hostname == "remote")
    #expect(member.lossRate == "-")
}

@Test func runtimeInfoTotalsTrafficFromPeerRoutePairs() throws {
    let json = """
    {
      "peer_route_pairs": [
        { "peer": { "peer_id": 1, "conns": [ { "stats": { "rx_bytes": 100, "tx_bytes": 200, "latency_us": 900 } } ] } },
        { "peer": { "peer_id": 2, "conns": [ { "stats": { "rx_bytes": 300, "tx_bytes": 400 } } ] } }
      ]
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let totals = info.trafficTotals

    #expect(totals.txBytes == 600)
    #expect(totals.rxBytes == 400)
    #expect(info.peer_route_pairs?.first?.peer?.conns?.first?.stats?.latency_us == 900)
}

@Test func runtimeInfoKeepsValidCountersWhenOneConnectionHasMalformedStats() throws {
    let json = """
    {
      "my_node_info": { "hostname": "macbook", "version": "2.4.0", "peer_id": 100 },
      "peer_route_pairs": [
        {
          "route": { "peer_id": 200, "hostname": "office-mini", "cost": 2, "version": "2.4.0" },
          "peer": {
            "peer_id": 200,
            "conns": [
              { "stats": { "rx_bytes": { "unexpected": true }, "tx_bytes": "1024" } },
              { "stats": { "rx_bytes": "2048", "tx_bytes": "4096" }, "loss_rate": "0.1" }
            ]
          }
        }
      ]
    }
    """

    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let member = try #require(info.memberStatuses.first { !$0.isLocal })
    #expect(member.uploadTotal == "5.0 KiB")
    #expect(member.downloadTotal == "2.0 KiB")
    #expect(member.lossRate == "10%")
    #expect(member.latency == "-")
}

@Test func workspaceTabsExposeWorkspaceDestinations() {
    #expect(
        WorkspaceTab.allCases.map(\.rawValue)
            == ["Status", "Services", "View", "Config", "Logs", "Peers"]
    )
    #expect(
        WorkspaceTab.allCases.map(\.displayTitle)
            == ["Status", "Services", "Traffic", "Config", "Logs", "Peers"]
    )
}

@Test func runtimeInfoDecodesEasyTier272MemberSnapshot() throws {
    let json = """
    {
      "mesh": {
        "running": true,
        "my_node_info": {
          "peer_id": 100, "version": "2.7.2",
          "virtual_ipv4": { "address": { "addr": 173539841 }, "network_length": 24 },
          "stun_info": { "udp_nat_type": "PortRestricted", "tcp_nat_type": "Symmetric", "last_update_time": "1798390469" }
        },
        "peer_route_pairs": [{
          "route": {
            "peer_id": 200, "hostname": "test-peer", "cost": 1,
            "ipv4_addr": { "address": { "addr": 173539842 }, "network_length": 24 },
            "stun_info": { "udp_nat_type": "NoPAT" }
          },
          "peer": { "peer_id": 200, "conns": [{
            "tunnel": { "tunnel_type": "tcp" },
            "stats": { "rx_bytes": "1746", "tx_bytes": "1920", "rx_packets": "13", "tx_packets": "14", "latency_us": "162" }
          }] }
        }]
      }
    }
    """
    let snapshots = try JSONDecoder().decode([String: NetworkInstanceRunningInfo].self, from: Data(json.utf8))
    let info = try #require(snapshots["mesh"])
    let members = info.memberStatuses
    #expect(members.map(\.virtualIPv4) == ["10.88.2.1/24", "10.88.2.2/24"])
    #expect(members.map(\.natType) == ["Port Restricted", "No PAT"])
    #expect(members.first?.version == "2.7.2")
    #expect(info.my_node_info?.stun_info?.tcp_nat_type == 6)
    #expect(info.my_node_info?.stun_info?.last_update_time == 1_798_390_469)
    #expect(info.trafficTotals.rxBytes == 1746)
    #expect(info.trafficTotals.txBytes == 1920)
    let stats = info.peer_route_pairs?.first?.peer?.conns?.first?.stats
    #expect(stats?.rx_packets == 13)
    #expect(stats?.tx_packets == 14)
    #expect(stats?.latency_us == 162)
}

@Test func runtimeInfoDecodesOmittedZeroPartsOfConnectionIDs() throws {
    let json = """
    {
      "example": {
        "running": true,
        "my_node_info": { "virtual_ipv4": { "address": { "addr": 177246237 }, "network_length": 24 } },
        "peers": [
          { "peer_id": 1, "default_conn_id": {} },
          { "peer_id": 2, "default_conn_id": { "part2": 1, "part4": 4294967295 } },
          { "peer_id": 3 }
        ],
        "peer_route_pairs": [
          { "route": { "peer_id": 1 }, "peer": { "peer_id": 1, "default_conn_id": { "part1": 1, "part3": 2 } } }
        ]
      }
    }
    """
    let infos = try JSONDecoder().decode([String: NetworkInstanceRunningInfo].self, from: Data(json.utf8))
    let info = try #require(infos["example"])
    #expect(info.my_node_info?.assignedVirtualIPv4 == "10.144.144.29/24")
    #expect(info.peers?[0].default_conn_id == "00000000-0000-0000-0000-000000000000")
    #expect(info.peers?[1].default_conn_id == "00000000-0000-0001-0000-0000ffffffff")
    #expect(info.peers?[2].default_conn_id == nil)
    #expect(info.peer_route_pairs?.first?.peer?.default_conn_id == "00000001-0000-0000-0000-000200000000")
    #expect(info.memberStatuses.count == 2)
}

@Test func runtimeInfoIsolatesBadFieldsAndKeepsRealZeroValues() throws {
    let json = """
    {
      "running": true,
      "my_node_info": { "ipv4_addr": "10.0.0.1/24", "version": 4, "stun_info": ["unexpected"] },
      "peer_route_pairs": [
        null, "bad", { "route": { "peer_id": "invalid" } },
        {
          "route": {
            "peer_id": 7, "hostname": "seven", "cost": "invalid", "version": {},
            "ipv4_addr": { "address": { "addr": -1 } },
            "stun_info": { "udp_nat_type": "Symmetric", "last_update_time": [] }
          },
          "peer": {
            "peer_id": 7, "default_conn_id": { "part1": "invalid" },
            "conns": [null, 1, {
              "tunnel": { "tunnel_type": "wss", "local_addr": false },
              "loss_rate": "NaN",
              "stats": { "rx_bytes": "18446744073709551615", "tx_bytes": "1024", "latency_us": -1 }
            }]
          }
        },
        {
          "route": { "peer_id": 8, "cost": 1 },
          "peer": { "peer_id": 8, "conns": [{
            "loss_rate": 0, "stats": { "latency_us": 0, "rx_bytes": 0, "tx_bytes": "wrong" }
          }] }
        }
      ]
    }
    """
    let info = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
    let members = info.memberStatuses
    #expect(members.map(\.peerID) == ["local", "7", "8"])
    let local = try #require(members.first)
    #expect(local.virtualIPv4 == "10.0.0.1/24")
    #expect(local.version == "-")
    #expect(local.natType == "-")
    let seven = try #require(members.first { $0.peerID == "7" })
    #expect(seven.hostname == "seven")
    #expect(seven.routeCost == "-")
    #expect(seven.virtualIPv4 == "-")
    #expect(seven.version == "-")
    #expect(seven.tunnelProto == "wss")
    #expect(seven.natType == "Symmetric")
    #expect(seven.lossRate == "-")
    #expect(seven.uploadTotal == "1.0 KiB")
    #expect(seven.downloadTotal == "-")
    #expect(seven.latency == "-")
    let eight = try #require(members.first { $0.peerID == "8" })
    #expect(eight.routeCost == "P2P")
    #expect(eight.lossRate == "0%")
    #expect(eight.latency == "0 ms")
    #expect(eight.uploadTotal == "-")
    #expect(eight.downloadTotal == "0 B")
    #expect(RuntimeMemberStatusMetricsSnapshot(eight).applied(to: eight) == eight)
}

@Test func runtimeInfoStillRejectsInvalidLifecycleFields() {
    for json in [#"{"running":"maybe"}"#, #"{"error_msg":false}"#, #"{"instance_id":42}"#] {
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))
        }
    }
}

@MainActor
@Test func runtimeInfoSeparatesPendingDHCPFromMalformedIPv4AndRecoversOnRefresh() async throws {
    let client = RecordingToggleClient()
    let config = NetworkConfig(network_name: "sample")
    let store = EasyTierAppStore(client: client, networkSecretStore: MemoryNetworkSecretStore())
    store.configs = [config]
    store.selectedConfigID = config.id
    store.selectedTab = .status

    func refresh(address: String, version: String) async throws -> NetworkMemberStatus {
        let json = """
        {
          "running": true, "instance_id": "\(config.id)",
          "my_node_info": { "peer_id": 1, "virtual_ipv4": \(address), "version": \(version) }
        }
        """
        client.networkInfos = [config.network_name: try JSONDecoder().decode(NetworkInstanceRunningInfo.self, from: Data(json.utf8))]
        await store.refreshRuntime()
        return try #require(store.selectedMemberStatuses.first)
    }

    let starting = try await refresh(address: "null", version: "null")
    #expect(starting.availability == .assigningAddress)
    let malformed = try await refresh(address: #""bad""#, version: "42")
    #expect(malformed.virtualIPv4 == "-")
    #expect(malformed.availability != .assigningAddress)
    #expect(!store.selectedConfigIsReady)
    let ready = try await refresh(address: #""10.0.0.2/24""#, version: "42")
    #expect(ready.virtualIPv4 == "10.0.0.2/24")
    #expect(ready.version == "-")
    #expect(store.selectedConfigIsReady)
    let recovered = try await refresh(address: #""10.0.0.2/24""#, version: #""2.7.2""#)
    #expect(recovered.version == "2.7.2")
}
