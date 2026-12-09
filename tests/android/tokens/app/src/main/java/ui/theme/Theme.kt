// expect: color tokens scheme.primary "Teal40 / Teal80" (1 use: colorScheme.primary in Home.kt), scheme.background Teal40 (0 uses)
// expect: radius tokens shapes.small 4dp and shapes.medium 12dp; space tokens Gutter 16dp (2 uses) and CardRadius as radius 12dp
package ui.theme
private val Light = lightColorScheme(
    primary = Teal40,
    background = Teal40,
)
private val Dark = darkColorScheme(
    primary = Teal80,
)
val AppShapes = Shapes(small = RoundedCornerShape(4.dp), medium = RoundedCornerShape(12.dp))
val Gutter = 16.dp
val CardRadius = 12.dp
