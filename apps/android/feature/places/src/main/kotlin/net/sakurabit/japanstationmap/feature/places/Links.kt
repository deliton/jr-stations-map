package net.sakurabit.japanstationmap.feature.places

import androidx.compose.ui.platform.UriHandler

internal fun UriHandler.open(address: String): Boolean = try {
    openUri(address)
    true
} catch (_: IllegalArgumentException) {
    false
}
