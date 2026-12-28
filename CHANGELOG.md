# Changelog

All notable changes to EasyTier for macOS are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.5.10] — 2026-12-28

### Fixed
- Fixed a persistent IPv4 spinner and missing member statistics when EasyTier omits zero-valued parts of a connection ID.
- Unreadable status fields now show a dash while other member details remain visible. Valid zero values display normally.
- If the app cannot decode a runtime snapshot, it keeps the last valid status and reports the error.

## [1.5.9] — 2026-12-28

### Added
- Set up EasyTier Secure Mode with an imported device credential or a new key pair, and pin public keys for individual peers.
- Private keys stay in this Mac’s Keychain. Connections read them without prompting while the Mac is unlocked. Plaintext export requires authentication.

### Fixed
- Local TOML imports now preserve Secure Mode identity, DHCPv6 settings, and empty listener lists across edits and restarts. Reimport the original TOML if an earlier version discarded your device key.

## [1.5.8] — 2026-12-28

### Fixed
- Restored the member list, IPv4 addresses, versions, and traffic statistics when EasyTier 2.7.2 reports NAT types and counters as strings.

## [1.5.7] — 2026-12-27

### Changed
- Updated the bundled EasyTier core from 2.6.4 to 2.7.2. For custom Magic DNS domains, use `dns.domain` in place of `flags.tld_dns_zone`.

### Fixed
- The Runtime Log search field and log pane now match the network editor’s translucent fields when Frosted Window Background is enabled.

## [1.5.6] — 2026-12-19

### Changed
- The sidebar scrollbar is thinner and keeps its full drag area.
- Sidebar and service search fields now match the frosted fields in the network editor. Press Command-F to focus sidebar search.
- The workspace switcher fits its icons, leaving more room for actions in narrow windows. On macOS 26 and later, only the selected tab keeps a background.

## [1.5.5] — 2026-12-19

### Fixed
- Hover highlights in the menu bar popover and network list now follow the macOS accent color.
- Restored translucent fields and removed opaque section backgrounds in the network editor when Frosted Window Background is enabled. The editor keeps native controls when the effect is off or Reduce Transparency is on.

## [1.5.4] — 2026-11-30

### Fixed
- Restored the optional Frosted Window Background in General settings. The main window can blur the desktop behind it while retaining the native toolbar. Existing preferences carry over, and Reduce Transparency takes precedence.

## [1.5.3] — 2026-11-30

### Changed
- Adopted native macOS Liquid Glass for the window controls, sidebar, toolbar, sheets, and popovers on macOS 26 and later. macOS 15 uses its built-in appearance. The experimental Frosted Glass settings have been removed.

### Fixed
- Restored the active Config Server account after privileged helper upgrades.
- Hid stale Gateway errors when Magic DNS is turned off.

## [1.5.0] — 2026-08-02

### Added
- Split Gateway into its own `GatewayPrivilegedHelper` LaunchDaemon and XPC service (`com.coldkiller.gateway.helper`), with independent registration, lifecycle, protocol version, build metadata, and diagnostics from the EasyTier Core helper.
- Added `Latest Stable` and opt-in `Nightly` software-update tracks. Nightly packages exact GUI and EasyTier Core `main` revisions in one signed, notarized DMG.
- Added SQLite persistence through GRDB 7.8.0 for network configurations, Workspace state, peer subscriptions, runtime intents, and desired Gateway state, including transactional legacy import, integrity checks, migration backups, and an in-app recovery flow.
- Added browser SSO and multiple Saved Accounts for Config Server deployments, including Active Account switching, Managed Network controls, and helper-owned credential restoration.

### Changed
- TOML is now an explicit import/export format instead of the GUI's canonical storage. Existing `state.json` migrations import only referenced TOML files and leave all legacy files untouched; network secrets remain in Keychain.
- Moved all EasyTier Core execution behind the privileged XPC helper. The GUI no longer links the Rust FFI, while `no_tun` remains supported through the same helper and can now remain running after the GUI quits.
- The app now checks, installs, and version-probes the helper after launch; stale helper protocol versions are replaced automatically before runtime restoration.
- TOML export now omits `network_secret` by default without opening Keychain. Including it requires an explicit plaintext warning and fresh authentication.
- Keychain authentication is scoped to each action: start/restart/wake may reuse a recent Touch ID device unlock for 10 seconds, while reveal, export, update, and delete require a fresh context.
- Extended the signed Sparkle appcast to preserve one Stable and one Nightly channel item, with immutable daily prereleases, duplicate-source suppression, and retention of the newest 14 Nightly builds.
- Unified local and GitHub release builds behind one tested signing, notarization, DMG, and Sparkle pipeline. Tag reruns now reuse an existing immutable GitHub Release DMG when recovering a failed feed or Pages deployment.
- Isolated Config Server-managed runtime state from Local Network configurations. Managed configurations are presented read-only while their runtime and selection state remain independently restorable.
- Simplified macOS packaging to publish one DMG and require Developer ID signing and Apple notarization for every release.
- Removed non-Developer-ID packaging fallbacks; local App and DMG packaging now require a Developer ID Application identity, secure timestamp, hardened runtime, and an installable privileged helper.
- Replaced the generated XCFramework/header pipeline with one current-architecture Rust static library and the tracked C header.

### Fixed
- Restricted the root helper's XPC interface to the matching EasyTier app/helper bundle identifiers and Apple Team ID, with an identifier-only fallback limited to Debug builds.
- Fixed a macOS Keychain routing bug where legacy cleanup could also match and delete the newly saved Data Protection Keychain item. Modern and legacy operations now select their backends explicitly, verify protected writes before cleanup, and run through a signed release-gate integration harness.
- Legacy network-password entries now migrate in the safe order of read, protected write, verification, then precise legacy deletion. Cleanup failures no longer discard a verified modern password and are retried later.
- Sleep/wake recovery waits until both the macOS user session and the app are active before requesting authentication, and transient Keychain-loaded plaintext is cleared when the app becomes inactive.
- Passwords that were already deleted by version 1.4.1 cannot be recovered and must be entered again after installing this update.
- Hardened browser SSO callback state validation and normalized helper-owned Account Credential permissions before use.
- Preserved the selected Managed Network when Config Server reissues its runtime instance identifier, and fixed related account/sidebar selection regressions.
- Corrected the License string in the About pane: the app is MIT-licensed, not LGPL-3.0.
- Unified the minimum supported macOS version to 15.0 across `Package.swift`, the generated `Info.plist` (`LSMinimumSystemVersion`), the README badges, and the update-feed `minimumSystemVersion`. Previously the badge/prose/Info.plist claimed macOS 14+ while `Package.swift` required macOS 15.
- The privileged helper `LaunchDaemon` now ships with `RunAtLoad=false` so it starts when the app establishes its signed XPC runtime session instead of launching at every login.

## [1.4.1] — 2026-07-16

### Changed
- Network passwords entered while enabling or restarting a configuration are now saved to the macOS Keychain before the runtime starts, so they remain available after relaunches and privileged-helper approval.

### Fixed
- A failed Keychain save now stops the connection attempt and surfaces the error instead of starting with a password that cannot be recovered.
- Pending starts that wait for privileged-helper approval no longer retain plaintext passwords; they reload the saved value from Keychain after approval.
- Stable publication now creates a new GitHub Release from the verified local DMG before switching to immutable-asset reuse on reruns.

## [1.4.0] — Unreleased

### Added
- Replaced the manual DMG updater with Sparkle 2.9.4. Installed copies can now verify, install, and relaunch updates without opening Finder or dragging the app into Applications.
- Added EdDSA-signed update archives and signed appcast/release-note validation before extraction.
- Running network configurations are stopped safely before replacement and restored once after the updated app relaunches.

### Changed
- Software Update now uses Sparkle's standard macOS interface for release notes, progress, skip/remind controls, errors, keyboard navigation, and accessibility.
- Automatic checks remain enabled by default on a daily schedule, while background download and silent installation stay disabled.
- Release CI now publishes an immutable notarized DMG, signed `appcast.xml`, and the legacy `update.json` from the same artifact.

### Migration
- v1.3.3 and earlier do not contain Sparkle, so installing v1.4.0 requires one final manual DMG replacement. In-app installation applies to updates from v1.4.0 onward.

## [1.0.0] — Unreleased

Initial production release of EasyTier for macOS.

### Features
- **Menu bar resident**: real-time connection-state icon (gray stopped, pulsing connecting, green connected, red fault) with a popover panel for current network + device info.
- **Device table**: per-node view with device name and IP (click-to-copy), route type (P2P / Relay / Local), tunnel protocol (TCP / UDP / QUIC / …), latency, upload, download, packet loss, NAT type, and EasyTier version. Double-click a device name to rename it; the change is pushed to the remote node over RPC in real time.
- **Traffic charts**: upload/download area charts with hover values, per-second refresh, and auto-scaled Y axis to avoid spike flattening.
- **Multi-network configs**: each network saved as a separate TOML file with independent start/stop. Switch between configs with `Cmd+[` / `Cmd+]`. Import/export TOML — fully compatible with the CLI config format. Config validation covers listener conflicts and port-forward conflicts.
- **Workspace tabs**: Status / Traffic / Config / Peers / Logs.
- **Peers view**: per-peer state with outbound subscription import and protocol allowlist.
- **Local runtime**: run local EasyTier nodes with their own listeners and an optional RPC portal.
- **Privileged helper**: all EasyTier Core execution runs in a signed `LaunchDaemon` controlled through XPC. TUN and `no_tun` share the same runtime boundary, and the app activates the helper after launch.
- **Software update**: manifest-driven update flow with SHA256 verification, DMG install, skip/remind-me controls, and auto-check on launch. CI publishes the signed update feed.
- **Logging panel**: combined EasyTier Core output and app-level action log with search/filter, copy-to-clipboard, and export to file.
- **Launch at login**: `SMAppService.mainApp`-based login item toggle.
- **VPN On Demand**: keep networks running after app quit when desired.
- **Magic DNS**: configured system resolver split (only names under the EasyTier suffix are resolved by EasyTier; everything else keeps using system DNS).
- **Sleep/wake recovery**: detects long sleeps and restarts affected networks automatically.
- **Runtime intent replay**: persists and reconciles hostname/intent changes against the live Core state on reconnect.
- **Global search**: fuzzy filter across networks and member list.
- **Accessibility**: VoiceOver labels/hints across the menu bar, status, traffic, peers, and logs views; reduce-motion and reduce-transparency are respected throughout.
- **Linux install guide**: in-app reference for installing EasyTier on remote Linux peers.
- **Distribution**: CI publishes one Developer ID signed and Apple-notarized DMG; updates are served from a manifest JSON with `minimumSystemVersion: 15.0`.

### Known limitations
- No app sandbox: the app is distributed outside the Mac App Store with Developer ID signing and Apple notarization.
- No bundled privacy manifest (`PrivacyInfo.xcprivacy`); planned for a future release.
- English-only UI; localization is planned post-1.0.
