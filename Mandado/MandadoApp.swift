import SwiftUI

@main
struct MandadoApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var phase
    init() {
        #if DEBUG
        Catalog.selfTest()
        #endif
    }
    var body: some Scene {
        WindowGroup {
            TabView {
                ListaView().tabItem { Label("Lista", systemImage: "cart") }
                MenuView().tabItem { Label("Menú", systemImage: "fork.knife") }
                GuardarView().tabItem { Label("Guardar", systemImage: "refrigerator") }
                ClaudeView().tabItem { Label("Claude", systemImage: "sparkles") }
            }
            .environment(store)
            .onChange(of: phase) { _, p in if p == .active { store.refresh() } }
        }
    }
}
