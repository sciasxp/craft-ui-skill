package com.example.gates

// Each "expect" comment names what the next code line must produce; "none" means no hit.
// The long-press opens actions that also sit in a DropdownMenu: expect no R24 in this file.
@Composable
fun MenuRow(onDelete: () -> Unit) {
    // expect none
    SwipeToDismissBox(state = rememberSwipeToDismissBoxState(), backgroundContent = { }) { }
    DropdownMenu(expanded = true, onDismissRequest = { }) {
        DropdownMenuItem(text = { Text(stringResource(R.string.delete)) }, onClick = onDelete)
    }
}
