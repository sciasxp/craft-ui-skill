// expect: font token Brand fraunces (1 use); size tokens type.bodyLarge 16sp (1 use, through MaterialTheme), type.titleLarge 22sp; weight tokens type.bodyLarge regular,
// titleLarge semibold. No literal from this file: every line is a definition.
package ui.theme
val Brand = FontFamily(Font(R.font.fraunces))
val AppTypography = Typography(
    bodyLarge = TextStyle(
        fontSize = 16.sp,
        fontWeight = FontWeight.Normal,
    ),
    titleLarge = TextStyle(fontFamily = Brand, fontSize = 22.sp, fontWeight = FontWeight.W600),
)
