package net.sakurabit.japanstationmap.core.data

internal sealed interface LibraryKey {
    data object Dataset : LibraryKey

    data class Station(val id: String) : LibraryKey

    data class History(val stationId: String) : LibraryKey

    data class Places(val stationId: String) : LibraryKey

    data class Place(val id: String) : LibraryKey

    data class Line(val id: String) : LibraryKey

    data class Network(val zoom: Int) : LibraryKey

    data class Columns(val table: String) : LibraryKey

    data class Search(val query: String) : LibraryKey

    data class Nearest(val to: Coordinate, val limit: Int) : LibraryKey
}

internal class LibraryCache(capacity: Int) {
    val capacity = maxOf(1, capacity)
    private val values = LinkedHashMap<LibraryKey, Any?>(this.capacity, LOAD_FACTOR, true)

    val count: Int get() = values.size

    operator fun contains(key: LibraryKey): Boolean = values.containsKey(key)

    @Suppress("UNCHECKED_CAST")
    fun <Value> value(key: LibraryKey, load: () -> Value): Value {
        if (key in this) return values[key] as Value
        val value = load()
        values[key] = value
        if (values.size > capacity) values.remove(values.keys.first())
        return value
    }

    fun clear() = values.clear()

    private companion object {
        const val LOAD_FACTOR = 0.75f
    }
}
