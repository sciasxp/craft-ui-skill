package com.example.gates

// Each "expect" comment names what the next code line must produce; "none" means no hit.
@Composable
fun Gates(onDone: () -> Unit) {
    Column {
        // expect F4 clickable
        Text("open", Modifier.clickable { onDone() })
        // expect none: a clickable that names its role is a button to TalkBack
        Text("open", Modifier.clickable(role = Role.Button) { onDone() })
        // expect F4 tap-gesture
        Box(Modifier.pointerInput(Unit) { detectTapGestures { onDone() } })
        // expect F9 back-handler
        BackHandler { onDone() }
        // expect F9 back-handler
        PredictiveBackHandler { progress -> progress.collect { } }
        // expect F9 dismiss-block
        Dialog(onDismissRequest = onDone, properties = DialogProperties(dismissOnBackPress = false)) { }
        // expect F10 placeholder
        Text("Lorem ipsum dolor sit amet")
        // expect F10 placeholder
        Text("Item 3")
        // expect F11 emoji
        Text("🔥 Streak")
        // expect none: an emoji in a log line is not an icon
        Log.d("Gates", "🔥 debug")
        // expect R1 gradient
        Box(Modifier.background(Brush.verticalGradient(listOf(Purple, Blue))))
        // expect R2 blur
        Image(painter, null, Modifier.blur(16.dp))
        // expect R4 shadow
        Card(Modifier.shadow(8.dp)) { }
        // expect R4 colored-shadow
        Card(Modifier.shadow(12.dp, spotColor = accent)) { }
        // expect R8 caps-tracking
        Text(label.uppercase())
        // expect R8 caps-tracking
        Text("Section", letterSpacing = 1.5.sp)
        // expect none: zero tracking is the default
        Text("Section", letterSpacing = 0.sp)
        // expect R9 drawer
        ModalNavigationDrawer(drawerContent = { }) { }
        // expect R13 loop
        val alpha by transition.animateFloat(0f, 1f, infiniteRepeatable(tween(800)), label = "pulse")
        // expect R16 weight
        Text("thin", fontWeight = FontWeight.Light)
        // expect F1 font-literal and R16 weight: a font built in a view is a literal outside the tokens
        val brand = FontFamily(Font(GoogleFont("Inter"), provider))
        // expect R18 filler
        Button(onClick = onDone) { Text("Get Started") }
        // expect R20 appearance-lock
        AppTheme(darkTheme = true) { }
    }
}

// expect F9 back-handler
override fun onBackPressed() { }

// expect R20 appearance-lock
fun lock() = AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES)
