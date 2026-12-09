import SwiftUI

// R18 filler: "Welcome!" ends in "!", so the match cannot end on a word boundary there.
struct Filler: View {
    var body: some View {
        VStack {
            // expect R18
            Text("Welcome!")
            // expect nothing: no exclamation mark
            Text("Welcomed back")
        }
    }
}
