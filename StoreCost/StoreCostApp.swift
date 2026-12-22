import SwiftUI

@main
struct StoreCostApp: App {
    @StateObject private var store = ProductStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Color(red: 0.25, green: 0.48, blue: 0.87))
        }
    }
}
