package net.sakurabit.japanstationmap.feature.places

import androidx.compose.ui.platform.UriHandler
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LinksTest {
    private val opened = mutableListOf<String>()
    private val phone = object : UriHandler {
        override fun openUri(uri: String) {
            require(uri.startsWith("https:")) { "No app opens $uri" }
            opened += uri
        }
    }

    @Test
    fun aLinkOpensAndOneThatNoAppTakesIsLeftAlone() {
        assertTrue(phone.open("https://toji.or.jp/"))
        assertFalse(phone.open("toji"))
        assertEquals(listOf("https://toji.or.jp/"), opened)
    }
}
