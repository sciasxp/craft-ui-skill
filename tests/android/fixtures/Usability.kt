package com.example.gates

// Each "expect" comment names what the next code line must produce; "none" means no hit.
// The file has a long-press action and no DropdownMenu: expect one R24 on the first onLongClick.
@Composable
fun Row(item: Item, onDelete: () -> Unit) {
    // expect none: combinedClickable with a role is a button; the R24 is reported at the onLongClick line
    Box(Modifier.combinedClickable(role = Role.Button,
        // expect R24 gesture-only
        onLongClick = onDelete, onClick = { }))
    IconButton(onClick = onDelete) {
        // expect F4 unlabeled-icon-button
        Icon(Icons.Default.Delete, contentDescription = null)
    }
    // expect F4 unlabeled-icon-button
    FloatingActionButton(onClick = { }) { Icon(Icons.Default.Add, null) }
    IconButton(onClick = onDelete) {
        // expect none: the icon names the target
        Icon(Icons.Default.Delete, contentDescription = stringResource(R.string.delete_chapter, item.title))
    }
    // expect none: a decorative image with no button around it
    Image(painterResource(R.drawable.cover), contentDescription = null)
    // expect R15 accent-bar (a painted 4 dp bar)
    Box(Modifier.width(4.dp)
        .fillMaxHeight()
        .background(MaterialTheme.colorScheme.primary))
    // expect none for R15: a gap of the same width is not a bar. It is the file's one R17 literal (value 4)
    Spacer(Modifier.width(4.dp))
    // expect R15 accent-bar
    VerticalDivider(thickness = 3.dp, color = MaterialTheme.colorScheme.primary)
}

suspend fun save(repo: Repo) {
    // expect F16 silent-failure (empty catch)
    try { repo.save() } catch (e: IOException) { }
    // expect F16 silent-failure on the catch line (the comment does not count as handling)
    try {
        repo.save()
    } catch (e: Exception) {
        // ignore
    }
    // expect F16 silent-failure (getOrNull drops the error, two lines down)
    val saved = runCatching {
        repo.save()
    }.getOrNull()
    // expect none: the failure is handled
    runCatching { repo.save() }.onFailure { showError(it) }
}
