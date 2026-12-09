import SwiftUI

// Animates through a project helper that already handles Reduce Motion.
// expect F7 in every case except `helper`, which runs with REDUCE_MOTION_HELPERS=motionAware.
struct MotionHelper: View {
    @State private var open = false
    var body: some View {
        Text("toggle").onChange(of: open) { withAnimation(.motionAware(.spring)) { } }
    }
}
