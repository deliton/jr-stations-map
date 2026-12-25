package net.sakurabit.japanstationmap.feature.places

data class PhotoPager(val count: Int, private val wanted: Int = 0) {
    val index: Int = wanted.coerceIn(0, maxOf(count - 1, 0))

    fun select(target: Int): PhotoPager = PhotoPager(count, target)

    fun next(): PhotoPager = select(index + 1)

    fun previous(): PhotoPager = select(index - 1)
}
