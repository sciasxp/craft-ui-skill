// expect: color tokens Brand "#0b7285 / #66d9e8" (colorset, light then dark; 2 uses), AccentColor #3b5bdb (1 use: Color.accentColor; where ends in "(global tint)")
// expect: color token Color.ink #1a1a1a (1 use, as .ink); font token Font.display Fraunces and size token Font.display 28pt (1 use)
// expect: radius token Radius.card 12pt (1 use); space tokens Spacing.gutter 16pt (2 uses), Spacing.tight 8pt (0 uses)
// expect: no literal from this file: every line below is a definition
import SwiftUI
extension Color {
    static let ink = Color(red: 0.102, green: 0.102, blue: 0.102)
}
extension Font {
    static let display = Font.custom("Fraunces", size: 28)
}
enum Radius {
    static let card: CGFloat = 12
}
// expect: color tokens Palette.error .red (1 use) and Palette.muted .primary.opacity(0.65) (0 uses): roles over system values
enum Palette {
    static let error: Color = .red
    static let muted: Color = .primary.opacity(0.65)
}
// expect: size token readerBody() .body (1 use), a text style set through a View extension
extension View {
    func readerBody() -> some View { font(.body) }
}
enum Spacing {
    static let gutter: CGFloat = 16
    static let tight = 8.0
}
