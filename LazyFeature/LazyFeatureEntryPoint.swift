import CoreInterfaces
import SwiftUI

/// The @objc name MUST match NSPrincipalClass in the framework's Info.plist —
/// it pins the ObjC runtime name so the host can find this class regardless
/// of Swift module-name mangling.
@objc(LazyFeatureEntryPoint)
public final class LazyFeatureEntryPoint: NSObject, FeaturePlugin {

    public required override init() {
        super.init()
    }

    public var featureIdentifier: String { "com.myapp.lazyfeature" }

    /// Returns `some View` — the concrete type is inferred as the protocol's
    /// `Screen` associated type. No AnyView needed in plugin code.
    @MainActor
    public func makeScreen() -> some View {
        Text("Dynamic Feature Loaded!")
            .font(.largeTitle)
    }
}
