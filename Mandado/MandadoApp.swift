import SwiftUI

@main
struct MandadoApp: App {
    @State private var store = Store()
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
        }
    }
}
