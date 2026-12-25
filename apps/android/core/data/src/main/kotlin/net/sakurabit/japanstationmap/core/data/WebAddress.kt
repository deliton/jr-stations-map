package net.sakurabit.japanstationmap.core.data

import java.net.IDN

object WebAddress {
    private val site = Regex("^(https?://)([^/?#]+)(.*)$", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
    private const val ALLOWED = "-._~:/?#[]@!$&'()*+,;=%"
    private const val LAST_ASCII = '\u007F'

    fun of(text: String): String? = site.matchEntire(text)?.let(::siteAddress) ?: encoded(text).ifEmpty { null }

    fun website(text: String): String? = site.matchEntire(text)?.let(::siteAddress)

    private fun siteAddress(match: MatchResult): String? {
        val (scheme, host, rest) = match.destructured
        val name = if (host.all { it <= LAST_ASCII }) encoded(host) else asciiHost(host) ?: return null
        return scheme + name + encoded(rest)
    }

    private fun asciiHost(host: String): String? = runCatching { IDN.toASCII(host) }.getOrNull()

    private fun encoded(text: String): String = buildString {
        for (byte in text.encodeToByteArray()) {
            val character = byte.toInt().toChar()
            if (byte >= 0 && (character.isLetterOrDigit() || character in ALLOWED)) {
                append(character)
            } else {
                append('%').append("%02X".format(byte))
            }
        }
    }
}
