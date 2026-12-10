// expect: screen LibraryView (it sets a navigation title); RowView is not a screen
import SwiftUI
struct LibraryView: View {
    var body: some View {
        // expect next: color system .secondary; uses of Brand (asset symbol) and Spacing.gutter
        VStack(spacing: 12) {
            // expect above: space literal 12pt
            Text("Library").font(.display).foregroundStyle(.secondary).background(Color.brand).padding(Spacing.gutter)
            // expect next: size system .headline, weight system .semibold, color token Color.ink use, Color("Brand") use
            Text("Recent").font(.headline).fontWeight(.semibold).foregroundStyle(Color.ink).tint(Color("Brand"))
            // expect next: size literal 13pt, weight system .bold, color literal #777777, radius literal 6pt, space literal 20pt
            Text("Nothing here yet").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: "777777")).clipShape(.rect(cornerRadius: 6)).padding(.horizontal, 20)
            // expect next: radius token use Radius.card; space system padding(); radius system Capsule; color system .systemBackground
            RoundedRectangle(cornerRadius: Radius.card).padding().background(Color(.systemBackground)); Capsule()
            // expect next: icons sf-symbols (book) and sf-symbols.fill (star.fill); icon literal asset image
            Image(systemName: "book"); Label("Starred", systemImage: "star.fill"); Image("logo")
            // expect next: motion system .easeInOut and .snappy; motion literal 0.3s; color system .accentColor is the colorset row
            Text("x").animation(.easeInOut(duration: 0.3), value: 1).animation(.snappy, value: 2).foregroundStyle(Color.accentColor)
            // expect next: font literal Avenir and size literal 15pt; a use of Spacing.gutter
            Text("y").font(.custom("Avenir", size: 15)).padding(Spacing.gutter)
            // expect next: uses of Palette.error and readerBody()
            Text("z").foregroundStyle(Palette.error).readerBody()
            // expect next: color system .tertiary (strokeBorder is a color modifier); a second use of Radius.card
            RoundedRectangle(cornerRadius: Radius.card).strokeBorder(.tertiary)
        }
        .navigationTitle("Library")
    }
}
struct RowView: View {
    var body: some View { Text("row") }
}
struct SettingsScreen: View {
    // expect: screen SettingsScreen (by name)
    var body: some View { Form {} }
}
#Preview {
    // masked: expect nothing
    Text("p").foregroundStyle(Color(hex: "123456")).padding(40)
}
