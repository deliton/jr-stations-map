package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.PlaceCategory
import net.sakurabit.japanstationmap.core.data.TravelDistance

data class Place(
    val id: String,
    val name: LocalizedText,
    val category: PlaceCategory,
    val distances: List<TravelDistance>,
    val note: LocalizedText? = null,
    val photo: Photo? = null,
) {
    val icon: JRIcons
        get() =
            when {
                distances.any { it.isFerry } -> JRIcons.Ferry
                distances.any { it.isRide } -> JRIcons.Train
                else -> JRIcons.Walker
            }
}

@Composable
fun CategoryTag(
    category: PlaceCategory,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier =
            modifier
                .background(JRColor.ChromeScrim.color, CircleShape)
                .height(24.dp)
                .padding(horizontal = Space.pt9),
        horizontalArrangement = Arrangement.spacedBy(Space.pt6),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(7.dp).background(category.tint.color, CircleShape))
        JRText(stringResource(category.title), JRTextStyle.SmallLabel, JRColor.OnDark.color)
    }
}

@Composable
fun PlaceCard(
    place: Place,
    onSelect: (Place) -> Unit,
    modifier: Modifier = Modifier,
) {
    PlainButton({ onSelect(place) }, modifier.testTag("placeCard.${place.id}")) {
        Column(
            Modifier
                .fillMaxWidth()
                .clip(ContinuousShape(Radius.pt18))
                .background(JRColor.Surface.color),
        ) {
            Box(Modifier.fillMaxWidth().aspectRatio(1f).clipToBounds()) {
                PlacePicture(place, Modifier.matchParentSize())
                CategoryTag(place.category, Modifier.padding(Space.pt8))
            }
            PlaceDetails(place)
        }
    }
}

@Composable
private fun PlacePicture(
    place: Place,
    modifier: Modifier,
) {
    if (place.photo == null) {
        EmptyPhoto(place.category.icon, Size.hub, modifier)
    } else {
        CachedPhoto(place.photo, PhotoFallback(place.category.icon, Size.hub), modifier)
    }
}

@Composable
private fun PlaceDetails(place: Place) {
    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .padding(start = Space.pt12, top = Space.pt10, end = Space.pt12, bottom = Space.pt12),
        verticalArrangement = Arrangement.spacedBy(Space.pt2),
    ) {
        JRText(place.name.resolved(), JRTextStyle.CardTitle, JRColor.Ink.color, fit = TextFit(maxLines = 2))
        if (place.name.japanese != place.name.english) {
            JRText(place.name.counterpart(), JRTextStyle.JpCaption, JRColor.TextSecondary.color)
        }
        Row(
            modifier = Modifier.padding(top = Space.pt6),
            horizontalArrangement = Arrangement.spacedBy(Space.pt5),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            JRIcon(place.icon, Size.iconXS, JRColor.TextLabel.color)
            JRText(joined(place.distances), JRTextStyle.Label, JRColor.TextLabel.color)
        }
        place.note?.let { JRText(it.resolved(), JRTextStyle.Meta, JRColor.TextSecondary.color) }
    }
}

@Composable
fun PlaceGrid(
    places: List<Place>,
    onSelect: (Place) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt12)) {
        for (row in places.chunked(2)) {
            Row(
                modifier = Modifier.height(IntrinsicSize.Max),
                horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            ) {
                for (place in row) PlaceCard(place, onSelect, Modifier.weight(1f).fillMaxHeight())
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}
