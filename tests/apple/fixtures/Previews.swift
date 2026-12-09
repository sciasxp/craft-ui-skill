import SwiftUI

// Nothing in this file ships: every literal below is masked, so the file must produce no hit on any platform.
#Preview("Masked") {
    Color(red: 1, green: 0, blue: 0)
        .shadow(radius: 3)
}

struct Masked_Previews: PreviewProvider {
    static var previews: some View {
        Text("Lorem ipsum").font(.system(size: 12))
    }
}
