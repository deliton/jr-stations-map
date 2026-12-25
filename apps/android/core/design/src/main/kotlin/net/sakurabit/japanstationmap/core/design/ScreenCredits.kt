package net.sakurabit.japanstationmap.core.design

import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.TextSource

data class CreditLink(val text: String, val url: String? = null)

data class CreditLine(val id: String, val kind: Kind, val name: CreditLink, val license: CreditLink) {
    enum class Kind(val identifier: String) {
        Photo("photo"),
        Text("text"),
        OpenStreetMap("openStreetMap"),
        BaseMap("baseMap"),
        LineShapes("lineShapes")
    }

    companion object {
        val openStreetMap =
            CreditLine(
                id = "openStreetMap",
                kind = Kind.OpenStreetMap,
                name = CreditLink("© OpenStreetMap contributors", ScreenCredits.OPEN_STREET_MAP_COPYRIGHT),
                license = CreditLink("ODbL", ScreenCredits.OPEN_DATABASE_LICENSE)
            )

        val baseMap =
            CreditLine(
                id = "baseMap",
                kind = Kind.BaseMap,
                name = CreditLink("OpenFreeMap © OpenMapTiles", ScreenCredits.OPEN_MAP_TILES_PAGE),
                license = CreditLink(unbroken("CC BY 4.0"), ScreenCredits.ATTRIBUTION_LICENSE)
            )

        val lineShapes =
            CreditLine(
                id = "lineShapes",
                kind = Kind.LineShapes,
                name = CreditLink("国土数値情報（鉄道データ）"),
                license = CreditLink(unbroken("CC BY 4.0"), ScreenCredits.ATTRIBUTION_LICENSE)
            )

        fun of(photo: Photo): CreditLine = CreditLine(
            id = "photo." + ScreenCredits.key(photo),
            kind = Kind.Photo,
            name = CreditLink(photo.author),
            license = CreditLink(unbroken(photo.license), photo.sourceUrl)
        )

        fun of(source: TextSource): CreditLine = CreditLine(
            id = "text." + (source.url ?: source.title),
            kind = Kind.Text,
            name = CreditLink(source.title, source.url),
            license = CreditLink(unbroken(source.license), source.licenseUrl)
        )

        fun unbroken(text: String): String = text.replace(" ", "\u00A0").replace("-", "-\u2060")
    }
}

data class ScreenCredits(
    val photos: List<Photo>,
    val sources: List<TextSource>,
    val openStreetMap: Boolean,
    val lineShapes: Boolean,
    val baseMap: Boolean = false
) {
    val isEmpty: Boolean get() = lines.isEmpty()

    val lines: List<CreditLine>
        get() =
            photos.map { CreditLine.of(it) } +
                sources.map { CreditLine.of(it) } +
                listOfNotNull(
                    CreditLine.openStreetMap.takeIf { openStreetMap },
                    CreditLine.baseMap.takeIf { baseMap },
                    CreditLine.lineShapes.takeIf { lineShapes }
                )

    fun withBaseMap(): ScreenCredits = copy(openStreetMap = true, baseMap = true)

    companion object {
        const val OPEN_MAP_TILES_PAGE = "https://openmaptiles.org/"
        const val OPEN_STREET_MAP_PREFIX = "osm:"
        const val OPEN_STREET_MAP_COPYRIGHT = "https://www.openstreetmap.org/copyright"
        const val OPEN_DATABASE_LICENSE = "https://opendatacommons.org/licenses/odbl/1-0/"
        const val ATTRIBUTION_LICENSE = "https://creativecommons.org/licenses/by/4.0/"

        fun of(
            photos: List<Photo> = emptyList(),
            sources: List<TextSource> = emptyList(),
            places: List<PlaceSummary> = emptyList(),
            openStreetMap: Boolean = false,
            lineShapes: Boolean = false
        ): ScreenCredits = ScreenCredits(
            photos = (photos + places.mapNotNull { it.photo }).distinctBy(::key),
            sources = sources.distinctBy { it.url ?: it.title },
            openStreetMap = openStreetMap || places.any { it.id.startsWith(OPEN_STREET_MAP_PREFIX) },
            lineShapes = lineShapes
        )

        fun key(photo: Photo): String = listOf(photo.author, photo.license, photo.sourceUrl ?: "").joinToString("|")
    }
}
