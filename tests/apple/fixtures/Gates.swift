import SwiftUI

// Each "expect" comment names what the next code line must produce; "none" means no hit.
// The file animates and never reads accessibilityReduceMotion: expect one F7 on the first withAnimation.
struct Gates: View {
    var body: some View {
        // expect F4
        Text("tap").onTapGesture { withAnimation { } }
        // expect F8
        Color.clear.ignoresSafeArea()
        // expect F9
        Form { }.interactiveDismissDisabled()
        // expect F9
        List { }.navigationBarBackButtonHidden(true)
        // expect F10
        Text("Lorem ipsum dolor sit amet")
        // expect F10
        Text("Item 3")
        // expect F11
        Text("🔥 Streak")
        // expect none: an emoji in a log line is not an icon
        print("🔥 debug")
        // expect R1
        LinearGradient(colors: [.purple, .blue], startPoint: .top, endPoint: .bottom)
        // expect R2
        Text("x").background(.ultraThinMaterial)
        // expect R2
        Button("y") { }.buttonStyle(.glass)
        // expect R9
        NavigationStack { }.toolbar(.hidden)
        // expect R13
        Circle().animation(.easeInOut.repeatForever(), value: 1)
        // expect R15 (the bar starts at the Rectangle line)
        Rectangle()
            .fill(.tint)
            .frame(width: 4)
        // expect none: a hairline is not a bar
        Rectangle().frame(width: 1)
        // expect R16
        Text("thin").fontWeight(.ultraLight)
        // expect R16
        Text("brand").font(.custom("Inter-Regular", size: 17, relativeTo: .body))
        // expect R18
        Text("Get Started")
        // expect R20
        Text("lock").preferredColorScheme(.dark)
    }
}
