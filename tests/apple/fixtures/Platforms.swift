import SwiftUI

// Each branch carries one R4 shadow whose radius names it, so the expected output shows which branches were read.
// ios reads: 1, 3, 5, 7, 11, 13, 14.  macos reads: 2, 4, 6, 8, 9, 12, 13.
// catalyst reads: 1, 3, 5, 7, 9 (canImport(AppKit) is left to the build), 10, 13, 14.  all reads 1 to 14.
struct Platforms: View {
    var body: some View {
#if os(iOS)
        Text("1").shadow(radius: 1)
#elseif os(macOS)
        Text("2").shadow(radius: 2)
#endif
#if os(iOS) || os(visionOS)
        Text("3").shadow(radius: 3)
#else
        Text("4").shadow(radius: 4)
#endif
#if !os(macOS)
        Text("5").shadow(radius: 5)
#else
        Text("6").shadow(radius: 6)
#endif
#if canImport(UIKit)
        Text("7").shadow(radius: 7)
#elseif canImport(AppKit)
        Text("8").shadow(radius: 8)
#endif
#if canImport(AppKit)
        Text("9").shadow(radius: 9)
#endif
#if targetEnvironment(macCatalyst)
        Text("10").shadow(radius: 10)
#endif
#if os(iOS) && !targetEnvironment(macCatalyst)
        Text("11").shadow(radius: 11)
#endif
#if os(macOS)
        Text("12").shadow(radius: 12)
#endif
#if DEBUG
        Text("13").shadow(radius: 13)
#endif
#if os(iOS)
    #if DEBUG
        Text("14").shadow(radius: 14)
    #endif
#endif
    }
}
