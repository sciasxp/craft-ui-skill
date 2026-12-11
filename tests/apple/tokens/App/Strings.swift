// expect: string literal rows "not in a catalog" for Couldn't load chapters, Discard import and Voice provider (2 uses),
// and for the literals of LibraryView.swift (Recent, Nothing here yet, Starred, x, y, z, row; Library is a key);
// expect: nothing for the catalog's keys (Settings, Old title even though stale, Webnovel even though not translated),
// for Text(verbatim:), for an interpolated literal (its key is a format) and for a String the code returns
import SwiftUI
struct StringsView: View {
    @State private var failed = false
    var body: some View {
        VStack {
            Text("Settings"); Text("Old title"); Text("Webnovel")
            Text(verbatim: "v1.2"); Text("\(3) chapters")
            Picker("Voice provider", selection: .constant(0)) { Text("Settings").tag(0) }
                .accessibilityLabel("Voice provider")
            Button("Discard import", role: .cancel) {}
        }
        .alert("Couldn't load chapters", isPresented: $failed) {}
    }
    func message() -> String { return "Add your OpenAI API key in Settings." }
}
