// expect: color tokens Teal40 #0b7285 (2 uses) and Teal80 #66d9e8 (1 use), in Theme.kt; Scrim #00000080 (alpha kept, 0 uses)
// expect: color tokens Error "Color.Red" and Veil "Color.Black.copy(alpha = 0.4f)" (a role over a Compose constant: a token, no literal; 0 uses: the typed definition line is not a use)
package ui.theme
val Teal40 = Color(0xFF0B7285)
val Teal80 = Color(0xFF66D9E8)
val Scrim = Color(0x80000000)
val Error: Color = Color.Red
val Veil = Color.Black.copy(alpha = 0.4f)
