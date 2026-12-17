import SwiftUI

@main
struct IndiaBuildsAtlasApp: App {
    @StateObject private var store = AtlasStore()

    var body: some Scene {
        WindowGroup {
            AtlasRootView()
                .environmentObject(store)
                .preferredColorScheme(store.darkOverride == false ? .light : .dark)
                .onAppear { store.load() }
        }
    }
}
