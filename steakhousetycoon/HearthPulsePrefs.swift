import Foundation

final class QuarryPrefsRegistry {
    static let shared = QuarryPrefsRegistry()

    private let structKey = HearthGlyphLane.fromBytes(HearthMarkIota.appStructKey)
    private let launchKey = HearthGlyphLane.fromBytes(HearthMarkIota.firstLaunchKey)

    private init() {}

    var text: String {
        get { UserDefaults.standard.string(forKey: structKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: structKey) }
    }

    var isFirstLaunch: Bool {
        get {
            if UserDefaults.standard.object(forKey: launchKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: launchKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: launchKey) }
    }
}
