import SwiftUI

// Mac-only gates fire only with PLATFORM=macos or catalyst.
// The app scene has no .commands and no Settings: expect two F13 hits on the @main line.
@main
struct MacApp: App {
    var body: some Scene {
        WindowGroup { Text("main") }
            // expect R22
            .windowStyle(.hiddenTitleBar)
    }
}

struct MacRow: View {
    @State private var hovering = false
    var body: some View {
        // expect F14
        Text("row").onHover { hovering = $0 }
            // expect R21
            .fullScreenCover(isPresented: .constant(false)) { Text("cover") }
            // expect F7, and the F13 hits must still point at the @main line above it
            .onAppear { withAnimation { hovering = false } }
    }
}
