package net.sakurabit.japanstationmap.feature.map

import com.google.gson.JsonObject
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.StationDotFrame
import org.maplibre.geojson.Feature
import org.maplibre.geojson.FeatureCollection
import org.maplibre.geojson.Geometry
import org.maplibre.geojson.LineString
import org.maplibre.geojson.Point
import org.maplibre.geojson.Polygon
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

object MapFeatures {
    private const val CORNERS = 72
    val none: FeatureCollection = collection(emptyList())

    fun tracks(lines: List<ShadedLine>): FeatureCollection =
        collection(
            lines.map { line ->
                feature(track(line.path.coordinates)) { addProperty("express", line.isExpress) }
            },
        )

    fun shades(lines: List<ShadedLine>): FeatureCollection =
        collection(
            lines.flatMapIndexed { index, line ->
                line.pieces.map { piece ->
                    feature(track(piece.track)) {
                        addProperty("express", line.isExpress)
                        addProperty("order", index)
                        addProperty("color", piece.color.css)
                    }
                }
            },
        )

    fun glow(express: List<ExpressPath>): FeatureCollection =
        collection(express.map { feature(track(it.coordinates)) })

    fun links(stations: List<StationRecord>): FeatureCollection =
        collection(stations.map { feature(track(it.link)) })

    fun stations(marks: MapMarks): FeatureCollection =
        collection(
            marks.stations.mapIndexed { index, station ->
                feature(point(station.place)) {
                    addProperty("title", station.title)
                    addProperty("color", pinColor(station))
                    addProperty("order", index)
                    addProperty("isHub", station.id == marks.selected?.id)
                }
            },
        )

    fun places(
        places: List<MapPlaceRecord>,
        selectedId: String?,
    ): FeatureCollection = collection(places.map { stamped(it.coordinate, PinStamp.of(it, selectedId)) })

    fun tags(marks: MapMarks): FeatureCollection =
        collection(
            marks.tagged.mapNotNull { (id, side) ->
                val station = marks.stations.firstOrNull { it.id == id && id != marks.selected?.id }
                station?.let { stamped(it.place, TagStamp(marks.dot, side)) }
            },
        )

    fun stamped(
        place: Coordinate,
        stamp: Stamp,
    ): Feature = feature(point(place)) { addProperty("stamp", stamp.key) }

    fun one(feature: Feature?): FeatureCollection = collection(listOfNotNull(feature))

    fun circle(
        middle: Coordinate,
        meters: Double,
    ): Feature {
        val high = meters / METERS_PER_DEGREE
        val wide = high / cos(middle.latitude * PI / 180)
        val corners =
            (0..CORNERS).map { corner ->
                val turn = 2 * PI * (corner % CORNERS) / CORNERS
                Coordinate(middle.latitude + high * sin(turn), middle.longitude + wide * cos(turn))
            }
        return feature(Polygon.fromLngLats(listOf(corners.map(::point))))
    }

    fun pinColor(station: StationRecord): String =
        when {
            station.lineCount > 1 -> MapPalette.css(StationDotFrame.interchange.argb(false))
            station.isShinkansenStop -> MapPalette.css(JRColor.ShinkansenBeam.argb(false))
            else -> LineColor.rgb(station.lineColors.firstOrNull()).let { Tint(it.red, it.green, it.blue).css }
        }

    private fun collection(features: List<Feature>): FeatureCollection = FeatureCollection.fromFeatures(features)

    private fun feature(
        shape: Geometry,
        properties: JsonObject.() -> Unit = {},
    ): Feature = Feature.fromGeometry(shape, JsonObject().apply(properties))

    private fun track(places: List<Coordinate>): LineString = LineString.fromLngLats(places.map(::point))

    private fun point(place: Coordinate): Point = Point.fromLngLat(place.longitude, place.latitude)
}
