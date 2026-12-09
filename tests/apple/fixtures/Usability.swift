import SwiftUI

// Each "expect" comment names what the next code line must produce; "none" means no hit.
// The file swipes and has no context menu: expect one R24 on the first swipeActions.
struct Usability: View {
    @State private var items = ["a", "b"]

    var body: some View {
        List(items, id: \.self) { item in
            // expect R24
            Text(item).swipeActions { Button("Archive") { } }
        }
        // expect F17
        Button("Delete Chapter") { }
        // expect none
        Button("Delete Chapter", role: .destructive) { }
        // expect none
        Button("Deleted items") { }
            .accessibilityHint("Shows the bin")
    }

    func save() async {
        do {
            try await write()
            // expect F16
        } catch {}
        // expect F16
        try? await write()
        // expect F16
        _ = try? read()
        // expect none
        let value = try? read()
        // expect none
        try? await Task.sleep(for: .seconds(1))
        _ = value
    }

    func write() async throws { }
    func read() throws -> Int { 1 }
}
