import SwiftUI
import CoreInterfaces
import Observation

// MARK: - Typed feature identifiers

/// Every dynamically loadable framework, known at compile time.
/// Adding a case is the only change needed to support a new feature —
/// no stringly-typed paths anywhere else.
enum FeatureFramework: String, Sendable, CaseIterable {
    case lazyFeature = "LazyFeature"
}

// MARK: - Typed errors

enum PluginError: Error, Sendable {
    case frameworksFolderMissing
    case bundleNotFound(path: String)
    case loadFailed(reason: String)
    case principalClassMissing
    case principalClassNotAPlugin(className: String)
}

extension PluginError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .frameworksFolderMissing:
            "Cannot find the app's Frameworks folder."
        case .bundleNotFound(let path):
            "No framework bundle at \(path)."
        case .loadFailed(let reason):
            "Framework failed to load: \(reason)"
        case .principalClassMissing:
            "The framework has no principal class. Check NSPrincipalClass in its Info.plist."
        case .principalClassNotAPlugin(let className):
            "\(className) does not conform to FeaturePlugin."
        }
    }
}

// MARK: - Loader

/// Actor: `Bundle.load` is blocking disk I/O + dyld work, so it runs off the
/// main thread on the cooperative pool. Actor isolation also makes the cache
/// race-free — concurrent callers serialize, and an already-loaded framework
/// is never loaded twice.
actor PluginLoader {
    static let shared = PluginLoader()

    private var cache: [FeatureFramework: any FeaturePlugin.Type] = [:]

    /// Loads the framework (once) and returns its plugin type.
    /// Metatypes are Sendable, so the result crosses the actor boundary safely —
    /// unlike an `AnyView`, which is why view creation stays on the main actor.
    func pluginType(for feature: FeatureFramework) throws -> any FeaturePlugin.Type {
        if let cached = cache[feature] { return cached }

        guard let frameworksURL = Bundle.main.privateFrameworksURL else {
            throw PluginError.frameworksFolderMissing
        }

        let bundleURL = frameworksURL.appendingPathComponent("\(feature.rawValue).framework")
        guard let bundle = Bundle(url: bundleURL) else {
            throw PluginError.bundleNotFound(path: bundleURL.path)
        }

        do {
            try bundle.loadAndReturnError()
        } catch {
            throw PluginError.loadFailed(reason: error.localizedDescription)
        }

        guard let principalClass = bundle.principalClass else {
            throw PluginError.principalClassMissing
        }
        guard let pluginType = principalClass as? any FeaturePlugin.Type else {
            throw PluginError.principalClassNotAPlugin(className: NSStringFromClass(principalClass))
        }

        cache[feature] = pluginType
        return pluginType
    }
}

// MARK: - View model

@MainActor
@Observable
final class PluginManager {
    enum State {
        case idle
        case loading
        case loaded(identifier: String, screen: AnyView)
        case failed(PluginError)
    }

    private(set) var state: State = .idle

    private let loader: PluginLoader

    init(loader: PluginLoader = .shared) {
        self.loader = loader
    }

    func loadFeature(_ feature: FeatureFramework) async {
        if case .loading = state { return }
        state = .loading

        do {
            let pluginType = try await loader.pluginType(for: feature)
            let plugin = pluginType.init()
            state = .loaded(identifier: plugin.featureIdentifier,
                            screen: Self.erased(plugin))
        } catch let error as PluginError {
            state = .failed(error)
        } catch {
            state = .failed(.loadFailed(reason: error.localizedDescription))
        }
    }

    /// The only `AnyView` in the codebase. Erasure at a dlopen boundary is
    /// unavoidable (the host can't know the plugin's view type at compile
    /// time), but it happens exactly once, here. Taking `some FeaturePlugin`
    /// opens the existential so `makeScreen()` returns the concrete type.
    private static func erased(_ plugin: some FeaturePlugin) -> AnyView {
        AnyView(plugin.makeScreen())
    }
}
