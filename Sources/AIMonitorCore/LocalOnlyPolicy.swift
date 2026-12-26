import Foundation

public enum LocalOnlyPolicy {
    /// The public build has no account reader or network adapter.
    public static let permitsAccountAutomation = false

    /// Structural validity only. MonitorSnapshot drops the timestamp along with
    /// all supplied text if a required field is invalid. Age is evaluated at
    /// display time, so a valid snapshot can expire without being re-decoded.
    public static func accepts(snapshot: MonitorSnapshot) -> Bool {
        snapshot.refreshedAt != nil
    }
}
