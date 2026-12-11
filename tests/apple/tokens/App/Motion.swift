// expect: motion system .default for each withAnimation with no animation (SwiftUI's default), 2 uses
import SwiftUI
struct MotionView: View {
    @State private var on = false
    var body: some View {
        EmptyView().onAppear { withAnimation { on.toggle() } }.onDisappear { withAnimation() { on.toggle() } }
    }
}
