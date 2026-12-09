// expect: screen HomeScreen; destinations "home" and Settings (typed route)
package ui
@Composable
fun HomeScreen() {
    NavHost(nav, startDestination = "home") {
        composable("home") { HomeScreen() }
        composable<Settings> { SettingsScreen() }
    }
    // expect next: a use of the token scheme.primary (no system row), space token Gutter use
    Column(Modifier.background(MaterialTheme.colorScheme.primary).padding(Gutter)) {
        // expect next: a use of the token type.bodyLarge (no system row: the project defines it)
        Text("Library", style = MaterialTheme.typography.bodyLarge)
        // expect next: size literal 13sp, weight literal bold, color literal #777777
        Text("Nothing here yet", fontSize = 13.sp, fontWeight = FontWeight.Bold, color = Color(0xFF777777))
        // expect next: space literals 12dp and 8dp; radius literal 6dp
        Row(Modifier.padding(horizontal = 12.dp, vertical = 8.dp).clip(RoundedCornerShape(6.dp))) {}
        // expect next: space literal 24dp (a Spacer height), not a size
        Spacer(Modifier.height(24.dp))
        // expect next: icon system Icons.Filled and Icons.AutoMirrored.Outlined; icon literal drawable
        Icon(Icons.Filled.Home, null); Icon(Icons.AutoMirrored.Outlined.ArrowBack, null); Icon(painterResource(R.drawable.ic_logo), null)
        // expect next: motion literals 300ms and spring; motion system FastOutSlowInEasing; color literal Color.Red
        val a by animateFloatAsState(1f, tween(durationMillis = 300, easing = FastOutSlowInEasing)); val b = spring<Float>(); Box(Modifier.background(Color.Red))
        // expect next: one more use of Gutter; radius system CircleShape; color token surfaceTint from colors.xml used once
        Box(Modifier.padding(Gutter).clip(CircleShape).background(colorResource(R.color.surface_tint)))
    }
}
@Preview
@Composable
fun HomePreview() {
    // masked: expect nothing from a preview
    Text("x", color = Color(0xFF123456), fontSize = 40.sp)
}
