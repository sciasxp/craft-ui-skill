package com.example.gates

// Each "expect" comment names what the next code line must produce; "none" means no hit.
// R17 is one line per file, on the first literal: expect "R17 literal" at the padding(16.dp) line,
// 6 literals, values 4, 8, 12, 16, 24.
@Composable
fun Literals() {
    // expect F1 color-literal
    val brand = Color(0xFF6200EE)
    // expect F1 color-literal
    val red = Color(red = 1f, green = 0f, blue = 0f)
    // expect F1 color-literal
    Text("x", color = Color.Red)
    // expect F1 color-literal
    val parsed = Color(android.graphics.Color.parseColor("#FF0000"))
    // expect none: Transparent and Unspecified are not literals
    Box(Modifier.background(Color.Transparent))
    // expect none: a theme role is a token
    Text("x", color = MaterialTheme.colorScheme.primary)
    // expect F1 font-literal
    Text("x", fontSize = 18.sp)
    // expect F1 font-literal
    val face = FontFamily(Font(R.font.brand_regular))
    // expect F2 fixed-font
    Text("x", fontSize = with(LocalDensity.current) { 18.dp.toSp() })
    // expect F2 fixed-font
    CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = 1f)) { }
    // expect none: a type token scales with the font scale
    Text("x", style = MaterialTheme.typography.bodyLarge)
    Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Spacer(Modifier.height(24.dp))
        Surface(shape = RoundedCornerShape(12.dp)) { }
        LazyColumn(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 4.dp)) { }
        // expect none for R17: zero is not a spacing choice, and a token line is skipped
        Box(Modifier.padding(0.dp))
        Box(Modifier.padding(MaterialTheme.spacing.medium + 2.dp))
    }
}
