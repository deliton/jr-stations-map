package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import kotlin.math.max
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlaceKind
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.InterchangeHub
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.MapPin
import net.sakurabit.japanstationmap.core.design.MapPinSize
import net.sakurabit.japanstationmap.core.design.MapPlace
import net.sakurabit.japanstationmap.core.design.PinTail
import net.sakurabit.japanstationmap.core.design.ShinkansenTag
import net.sakurabit.japanstationmap.core.design.StationHubLabel
import net.sakurabit.japanstationmap.core.design.StationHubLabelFrame
import net.sakurabit.japanstationmap.core.design.TagSide
import net.sakurabit.japanstationmap.core.design.icon

sealed interface Stamp {
    val key: String
    val size: PlaneSize

    @Composable
    fun Draw()
}

data class PinStamp(val kind: PlaceKind, val isLarge: Boolean) : Stamp {
    override val key: String get() = "pin ${kind.category} ${kind.layer} $isLarge"
    override val size: PlaneSize get() = PlaneSize(WIDTH, HEIGHT)

    @Composable
    override fun Draw() {
        val place = MapPlace(LocalizedText("", ""), kind.category.icon, kind.layer)
        Box(Modifier.size(WIDTH.dp, (HEIGHT / 2).dp), contentAlignment = Alignment.BottomCenter) {
            MapPin(place, if (isLarge) MapPinSize.large else MapPinSize.small)
        }
    }

    companion object {
        const val WIDTH = 72.0
        const val HEIGHT = 124.0

        fun of(place: MapPlaceRecord, selectedId: String?) =
            PinStamp(place.kind, isLarge = place.isLandmark || place.id == selectedId)
    }
}

data class TagStamp(val dot: Double, val side: TagSide) : Stamp {
    override val key: String get() = "tag $dot $side"
    override val size: PlaneSize get() = PlaneSize(WIDTH, HEIGHT)

    @Composable
    override fun Draw() {
        Box(Modifier.size(WIDTH.dp, HEIGHT.dp), contentAlignment = Alignment.Center) {
            PlacedTag(TagLayout.box(isHub = false, dot = dot, side = side))
        }
    }

    private companion object {
        const val WIDTH = 220.0
        const val HEIGHT = 120.0
    }
}

data class HubStamp(val station: SelectedStation, val labelIsAbove: Boolean, val tag: TagSide?) : Stamp {
    override val key: String
        get() = "hub ${station.id} $labelIsAbove $tag"

    override val size: PlaneSize
        get() = PlaneSize(
            max(LEAST_WIDTH, StationHubLabelFrame.width(station.name) + 2 * MARGIN),
            HubBox.HEIGHT + 2 * MARGIN
        )

    @Composable
    override fun Draw() {
        StationHub(this, Modifier.size(size.width.dp, size.height.dp))
    }

    private companion object {
        const val MARGIN = 24.0
        const val LEAST_WIDTH = 220.0
    }
}

data object UserStamp : Stamp {
    override val key: String get() = "user"
    override val size: PlaneSize get() = PlaneSize(32.0, 32.0)

    @Composable
    override fun Draw() {
        Box(Modifier.size(32.dp), contentAlignment = Alignment.Center) {
            for ((color, diameter) in discs) {
                Box(
                    Modifier.size(diameter).background(
                        color.color.copy(
                            alpha = if (diameter ==
                                8.dp
                            ) {
                                0.9f
                            } else {
                                1f
                            }
                        ),
                        CircleShape
                    )
                )
            }
        }
    }

    private val discs = listOf(JRColor.OnColored to 28.dp, JRColor.Accent to 20.dp, JRColor.OnColored to 8.dp)
}

@Composable
fun StationHub(hub: HubStamp, modifier: Modifier = Modifier) {
    val label = HubBox.label(hub.station, hub.labelIsAbove)
    Box(modifier, contentAlignment = Alignment.Center) {
        Box(
            Modifier
                .offset(y = -(HubBox.POINTER_HEIGHT / 2).dp)
                .size(HubBox.POINTER_WIDTH.dp, HubBox.POINTER_HEIGHT.dp)
                .background(JRColor.OnColored.color, PinTail())
        )
        InterchangeHub(hub.station.lines, Modifier.offset(y = -HubBox.LIFT.dp))
        if (hub.station.isShinkansenStop && hub.tag != null) {
            PlacedTag(TagLayout.box(isHub = true, dot = 0.0, side = hub.tag))
        }
        StationHubLabel(hub.station.name, Modifier.offset(y = label.middle.y.dp).wrapContentSize(unbounded = true))
    }
}

@Composable
private fun PlacedTag(box: PlaneBox) {
    ShinkansenTag(Modifier.offset(box.middle.x.dp, box.middle.y.dp).wrapContentSize(unbounded = true))
}
