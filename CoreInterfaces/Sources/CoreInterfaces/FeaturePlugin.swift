import SwiftUI

/// Contract between the host app and dynamically loaded feature frameworks.
///
/// Conforming classes must:
/// - subclass `NSObject` and be exposed to the ObjC runtime with a stable name
///   (`@objc(ClassName)`), so `Bundle.principalClass` can find them, and
/// - be set as `NSPrincipalClass` in the framework's Info.plist.
///
/// `Screen` is a primary associated type, so plugin authors return
/// `some View` — no `AnyView` anywhere in plugin code. The host performs a
/// single type erasure at the dynamic-library boundary.
public protocol FeaturePlugin<Screen>: NSObject {
    associatedtype Screen: View

    init()

    var featureIdentifier: String { get }

    /// Views are main-actor; keeping the requirement isolated makes
    /// conformances safe under strict (Swift 6) concurrency checking.
    @MainActor @ViewBuilder func makeScreen() -> Screen
}
