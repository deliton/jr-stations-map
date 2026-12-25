package net.sakurabit.japanstationmap.core.data

enum class PinLayer {
    History,
    Sights,
}

enum class PlaceCategory {
    Temple,
    Shrine,
    Castle,
    Garden,
    View,
    Food,
    Museum,
    Park,
    Nature,
    Onsen,
    Leisure,
    Roadside,
    Historic,
    ;

    companion object {
        val outings: List<PlaceCategory> = listOf(Park, Nature, Onsen, Leisure, Roadside, Historic)
    }
}

data class PlaceKind(val category: PlaceCategory, val layer: PinLayer) {
    companion object {
        val history: Map<String, PlaceKind> = kinds(
            PinLayer.History,
            PlaceCategory.Temple,
            PlaceCategory.Shrine,
            PlaceCategory.Castle,
            PlaceCategory.Garden,
            PlaceCategory.Historic,
        )

        val sights: Map<String, PlaceKind> = kinds(
            PinLayer.Sights,
            PlaceCategory.View,
            PlaceCategory.Food,
            PlaceCategory.Museum,
            PlaceCategory.Park,
            PlaceCategory.Nature,
            PlaceCategory.Onsen,
            PlaceCategory.Leisure,
            PlaceCategory.Roadside,
        )

        val sightCategories: List<String> = sights.keys.sorted()

        fun of(data: String): PlaceKind =
            sights[data] ?: history[data] ?: PlaceKind(PlaceCategory.Temple, PinLayer.History)

        private fun kinds(layer: PinLayer, vararg categories: PlaceCategory): Map<String, PlaceKind> =
            categories.associate { it.name.lowercase() to PlaceKind(it, layer) }
    }
}
