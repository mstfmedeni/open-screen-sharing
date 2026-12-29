import Foundation

/// Reaches a computer some other way than the system's network: the host app's own VPN-less
/// tunnel (ClaudeDeck's in-app Tailscale node). libsharing dials OS sockets, so the relay hands
/// out a loopback address whose connections it carries to the computer.
///
/// Only where sockets are opened is the address swapped: the computer keeps its real address
/// (its identity, saved password and fingerprint). A relayed session runs plain VNC: High
/// Performance media is UDP to the computer's address, which a TCP relay can't carry.
nonisolated public protocol ConnectionRelay: AnyObject, Sendable {
    /// A loopback address that reaches `host`:`port`, or nil to dial it directly.
    func relayedAddress(host: String, port: Int) -> (host: String, port: Int)?
    /// Whether `host`:`port` takes a connection through the relay; nil when it isn't relayed
    /// (a loopback listener always accepts, so the usual check would always say yes).
    func answers(host: String, port: Int, timeout: TimeInterval) async -> Bool?
}

nonisolated public enum ScreenSharingRelay {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var installed: ConnectionRelay?

    /// The host app's relay (nil: always the system's network).
    public static var current: ConnectionRelay? {
        get { lock.withLock { installed } }
        set { lock.withLock { installed = newValue } }
    }

    /// The address to open sockets to for `address`, and whether it is relayed.
    static func transport(for address: ComputerAddress) -> (address: ComputerAddress, relayed: Bool) {
        guard let relayed = current?.relayedAddress(host: address.host, port: address.port) else { return (address, false) }
        return (ComputerAddress(host: relayed.host, port: relayed.port), true)
    }
}
