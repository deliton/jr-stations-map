package net.sakurabit.japanstationmap

sealed interface Route {
    val path: String

    data class Station(val id: String) : Route {
        override val path get() = "station/$id"
    }

    data class Nearby(val id: String) : Route {
        override val path get() = "nearby/$id"
    }

    data class Place(val id: String) : Route {
        override val path get() = "place/$id"
    }

    data class Line(val id: String) : Route {
        override val path get() = "line/$id"
    }

    data object Credits : Route {
        override val path get() = "credits"
    }

    companion object {
        private val pages: Map<String, (String) -> Route> =
            mapOf("station" to ::Station, "nearby" to ::Nearby, "place" to ::Place, "line" to ::Line)

        fun of(path: String): Route? {
            if (path == Credits.path) return Credits
            val id = path.substringAfter('/', "").trimStart('/')
            return if (id.isEmpty()) null else pages[path.substringBefore('/')]?.invoke(id)
        }
    }
}
