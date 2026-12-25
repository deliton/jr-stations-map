package net.sakurabit.japanstationmap.core.data

object EncodedPolyline {
    private const val OFFSET = 63
    private const val CHUNK_BITS = 5
    private const val CHUNK_MASK = 0x1FL
    private const val CONTINUES = 0x20L
    private const val PRECISION = 1e5

    fun decode(text: String): List<Coordinate> {
        val deltas = numbers(text)
        val points = ArrayList<Coordinate>(deltas.size / 2)
        var latitude = 0L
        var longitude = 0L
        for (index in 1 until deltas.size step 2) {
            latitude += deltas[index - 1]
            longitude += deltas[index]
            points += Coordinate(latitude / PRECISION, longitude / PRECISION)
        }
        return points
    }

    fun numbers(text: String): List<Long> {
        val numbers = ArrayList<Long>(text.length / 2)
        var result = 0L
        var shift = 0
        for (character in text) {
            val chunk = (character.code - OFFSET).toLong()
            result = result or ((chunk and CHUNK_MASK) shl shift)
            shift += CHUNK_BITS
            if (chunk < CONTINUES) {
                numbers += if (result and 1L == 1L) (result shr 1).inv() else result shr 1
                result = 0L
                shift = 0
            }
        }
        return numbers
    }
}
