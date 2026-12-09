package com.example.gates

// Nothing in this file ships: every literal below is masked, so the file must produce no hit.
@Preview(
    showBackground = true,
)
@Composable
private fun GatesPreview() {
    AppTheme(darkTheme = true) {
        Text("Lorem ipsum", color = Color(0xFF000000), fontSize = 12.sp, modifier = Modifier.padding(16.dp))
    }
}

@PreviewLightDark
@Composable
private fun DarkPreview() = AppTheme { Box(Modifier.shadow(4.dp)) { Text("Item 1") } }

@Preview(name = "phone", device = Devices.PHONE)
@Preview(name = "tablet", device = Devices.TABLET)
annotation class DevicePreviews

private class Names : PreviewParameterProvider<String> {
    override val values = sequenceOf("Lorem ipsum", "Title")
}
