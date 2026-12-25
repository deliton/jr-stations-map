package net.sakurabit.japanstationmap.feature.map

import java.io.File

object GlyphFile {
    private const val STACK = 1
    private const val GLYPH = 3
    private const val LETTER = 1

    fun letters(file: File): List<Int> = fields(file.readBytes())
        .filter { it.number == STACK }
        .flatMap { fields(it.bytes) }
        .filter { it.number == GLYPH }
        .map { glyph -> fields(glyph.bytes).first { it.number == LETTER }.value }

    private class Field(val number: Int, val value: Int, val bytes: ByteArray)

    private fun fields(bytes: ByteArray): List<Field> {
        val reader = Reader(bytes)
        return buildList { while (reader.hasMore) add(reader.field()) }
    }

    private class Reader(private val bytes: ByteArray) {
        private var at = 0
        val hasMore: Boolean get() = at < bytes.size

        fun field(): Field {
            val key = number()
            val value = number()
            if (key and 7 != 2) return Field(key shr 3, value, ByteArray(0))
            at += value
            return Field(key shr 3, value, bytes.copyOfRange(at - value, at))
        }

        private fun number(): Int {
            var result = 0
            var shift = 0
            while (true) {
                val byte = bytes[at++].toInt()
                result = result or ((byte and 0x7F) shl shift)
                if (byte >= 0) return result
                shift += 7
            }
        }
    }
}
