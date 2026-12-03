import SwiftUI
import UIKit

@main
struct CharLedgerApp: App {
    @UIApplicationDelegateAdaptor(QuarryAppLifecycleAnchor.self) var appDelegate

    init() {
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(HearthInk.deep)
        tab.shadowColor = UIColor(HearthInk.edge)
        for layout in [tab.stackedLayoutAppearance, tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance] {
            layout.normal.iconColor = UIColor(HearthInk.quiet)
            layout.normal.titleTextAttributes = [.foregroundColor: UIColor(HearthInk.quiet)]
            layout.selected.iconColor = UIColor(HearthInk.flame)
            layout.selected.titleTextAttributes = [.foregroundColor: UIColor(HearthInk.flame)]
        }
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }

    var body: some Scene {
        WindowGroup {
            QuarryPortalShell(loader: HearthIgnition()) {
                ContentView()
            }
            .preferredColorScheme(.dark)
            .tint(HearthInk.flame)
        }
    }
}
