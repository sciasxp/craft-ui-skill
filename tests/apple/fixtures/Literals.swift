import SwiftUI

// Each "expect" comment names what the next code line must produce; "none" means no hit.
struct Literals: View {
    var body: some View {
        // expect F1
        Color(red: 1, green: 0, blue: 0)
        // expect F1
        Color(hue: 0.5, saturation: 1, brightness: 1)
        // expect F1
        Color(.sRGB, red: 1, green: 1, blue: 1)
        // expect F1
        let a = UIColor(white: 0.5, alpha: 1)
        // expect F1
        let b = NSColor(calibratedRed: 1, green: 0, blue: 0, alpha: 1)
        // expect F1
        let c = NSColor(deviceHue: 0.1, saturation: 1, brightness: 1, alpha: 1)
        // expect F1
        let d = #colorLiteral(red: 1, green: 1, blue: 1, alpha: 1)
        // expect none: an asset-catalog color is a token
        Color("AccentInk")
        // expect F2
        Text("a").font(.system(size: 14))
        // expect F2
        Text("b").font(.custom("Charter", size: 14))
        // expect none: scales with Dynamic Type
        Text("c").font(.custom("Charter", size: 14, relativeTo: .body))
        // expect F2
        let e = NSFont.systemFont(ofSize: 13)
        // expect none (comment line): Color(red: 0, green: 0, blue: 0)
        // expect R17 once for this file: 4 literals, values 8, 12, 16 (cornerRadius counts: "Radius" alone is not a token)
        VStack(spacing: 8) { Text("d").padding(16).padding(.horizontal, 8) }
        RoundedRectangle(cornerRadius: 12)
        // expect none: the values come from the theme
        Text("e").padding(theme.spacing.large)
        RoundedRectangle(cornerRadius: Radius.card + 2)
    }
}
