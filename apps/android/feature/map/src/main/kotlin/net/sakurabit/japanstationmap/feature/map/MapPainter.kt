package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.StationDotFrame
import net.sakurabit.japanstationmap.core.location.UserFix
import org.maplibre.android.maps.Style
import org.maplibre.android.style.layers.PropertyFactory
import org.maplibre.android.style.layers.PropertyValue
import org.maplibre.android.style.sources.GeoJsonSource
import org.maplibre.geojson.FeatureCollection

interface MapPaper {
    fun draw(
        source: String,
        features: FeatureCollection,
    )

    fun look(
        layer: String,
        vararg values: PropertyValue<*>,
    )

    fun stamp(
        name: String,
        picture: Bitmap,
    )
}

class StylePaper(
    private val style: Style,
) : MapPaper {
    override fun draw(
        source: String,
        features: FeatureCollection,
    ) {
        if (style.isFullyLoaded) style.getSourceAs<GeoJsonSource>(source)?.setGeoJson(features)
    }

    override fun look(
        layer: String,
        vararg values: PropertyValue<*>,
    ) {
        if (style.isFullyLoaded) style.getLayer(layer)?.setProperties(*values)
    }

    override fun stamp(
        name: String,
        picture: Bitmap,
    ) {
        if (style.isFullyLoaded) style.addImage(name, picture)
    }
}

data class LineFeatures(
    val tracks: FeatureCollection,
    val shades: FeatureCollection,
    val glow: FeatureCollection,
) {
    companion object {
        fun of(
            lines: List<ShadedLine>,
            express: List<ExpressPath>,
        ) = LineFeatures(MapFeatures.tracks(lines), MapFeatures.shades(lines), MapFeatures.glow(express))
    }
}

class MapPainter(
    private val paper: MapPaper,
) {
    fun lines(lines: LineFeatures) {
        paper.draw("glow", lines.glow)
        paper.draw("tracks", lines.tracks)
        paper.draw("shades", lines.shades)
    }

    fun weigh(weight: LineWeight) {
        ShinkansenLook.glow.forEachIndexed { index, glow ->
            paper.look("glow-$index", opacity(glow.opacity), width(glow.width * weight.express))
        }
        paper.look("casing", width(weight.casing), opacity(if (weight.hasCasing) 1.0 else 0.0))
        paper.look("casing-express", width(weight.expressCasing))
        paper.look("line", width(weight.line))
        paper.look("line-express", width(weight.expressCore))
        paper.look("link-edge", width(weight.linkEdge))
        paper.look("link-core", width(weight.linkCore))
        val ring = StationDotFrame.RING * weight.dot / StationDotFrame.DIAMETER
        paper.look(
            "station",
            PropertyFactory.circleRadius((weight.dot / 2 - ring).toFloat()),
            PropertyFactory.circleStrokeWidth(ring.toFloat()),
        )
    }

    fun links(stations: List<StationRecord>) = paper.draw("links", MapFeatures.links(stations))

    fun stations(marks: MapMarks) {
        paper.draw("stations", MapFeatures.stations(marks))
        paper.draw("tags", MapFeatures.tags(marks))
    }

    fun places(
        marks: MapMarks,
        selectedId: String?,
    ) = paper.draw("places", MapFeatures.places(marks.places, selectedId))

    fun person(fix: UserFix?) {
        val spot = fix?.takeIf { it.isExact }
        val reach = fix?.takeUnless { it.isExact }
        paper.draw("user", MapFeatures.one(spot?.let { MapFeatures.stamped(it.coordinate, UserStamp) }))
        paper.draw("reach", MapFeatures.one(reach?.let { MapFeatures.circle(it.coordinate, it.accuracyMeters) }))
    }

    fun hub(
        stamp: HubStamp?,
        source: HubSource,
    ) = paper.draw(source.id, MapFeatures.one(stamp?.let { MapFeatures.stamped(it.station.coordinate, it) }))

    fun grow(
        source: HubSource,
        size: Double,
        opacity: Double,
    ) = paper.look(
        source.id,
        PropertyFactory.iconSize(size.toFloat()),
        PropertyFactory.iconOpacity(clamped(opacity, 0.0, 1.0).toFloat()),
    )

    fun stamps(pictures: Map<Stamp, Bitmap>) {
        for ((stamp, picture) in pictures) paper.stamp(stamp.key, picture)
    }

    private fun width(value: Double) = PropertyFactory.lineWidth(value.toFloat())

    private fun opacity(value: Double) = PropertyFactory.lineOpacity(value.toFloat())
}

enum class HubSource(
    val id: String,
) {
    Arriving("hub"),
    Leaving("hub-leaving"),
}
