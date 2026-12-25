package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalResources
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.TravelDistance
import java.text.Normalizer
import java.util.Locale

sealed interface SearchTile {
    data object Station : SearchTile

    data object Recent : SearchTile

    data class Line(
        val line: RailLine,
    ) : SearchTile

    data class Place(
        val icon: JRIcons,
        val layer: PinLayer,
    ) : SearchTile
}

@Composable
private fun SearchTile.look(): IconTileLook =
    when (this) {
        is SearchTile.Station -> tileLook(JRIcons.Train, JRColor.OnDark.color, JRColor.InkSurface.color)

        is SearchTile.Recent ->
            tileLook(JRIcons.ClockRecent, JRColor.TextLabel.color, JRColor.SurfaceSunken.color, Size.iconMD)

        is SearchTile.Line -> tileLook(JRIcons.Line, line.badge.label.color, line.badge.fill.color)

        is SearchTile.Place -> tileLook(icon, layer.onTint.color, layer.tint.color)
    }

private fun tileLook(
    icon: JRIcons,
    foreground: Color,
    background: Color,
    size: Dp = Size.icon,
): IconTileLook = IconTileLook(icon, size, foreground, background)

@Composable
fun SearchTileView(
    tile: SearchTile,
    modifier: Modifier = Modifier,
) {
    IconTile(tile.look(), Size.tile, ContinuousShape(Radius.pt12), modifier)
}

data class SearchHighlight(
    val prefix: String,
    val match: String,
    val suffix: String,
) {
    companion object {
        fun of(
            name: String,
            query: String,
        ): SearchHighlight {
            val needle = fold(query.trim()).first
            val (folded, places) = fold(name)
            val start = if (needle.isEmpty()) -1 else folded.indexOf(needle)
            if (start < 0) return SearchHighlight(name, "", "")
            val from = places[start]
            val until = places.getOrElse(start + needle.length) { name.length }
            return SearchHighlight(name.substring(0, from), name.substring(from, until), name.substring(until))
        }

        private fun fold(text: String): Pair<String, List<Int>> {
            val folded = StringBuilder()
            val places = mutableListOf<Int>()
            text.forEachIndexed { index, character ->
                val plain = Normalizer.normalize(character.toString(), Normalizer.Form.NFD).filterNot(::isMark)
                for (letter in plain.lowercase(Locale.ROOT)) {
                    folded.append(letter)
                    places += index
                }
            }
            return folded.toString() to places
        }

        private fun isMark(character: Char): Boolean =
            Character.getType(character) == Character.NON_SPACING_MARK.toInt()
    }
}

@Composable
private fun SearchHighlight.text(): AnnotatedString {
    val bold = SpanStyle(fontFamily = JRFonts.family(JRFace.SpaceGroteskBold, LocalResources.current))
    return buildAnnotatedString {
        append(prefix)
        withStyle(bold) { append(match) }
        append(suffix)
    }
}

data class SearchResult(
    val id: String,
    val name: LocalizedText,
    val meta: LocalizedText,
    val tile: SearchTile,
    val lines: List<RailLine> = emptyList(),
    val trailing: TravelDistance? = null,
)

data class SearchGroup(
    val id: String,
    val title: String,
    val results: List<SearchResult>,
)

private val rowPadding = Modifier.padding(vertical = Space.pt10, horizontal = Space.pt16)

@Composable
fun SearchResultRow(
    result: SearchResult,
    query: String,
    onSelect: (SearchResult) -> Unit,
    modifier: Modifier = Modifier,
) {
    val name = SearchHighlight.of(result.name.resolved(), query).text()
    SearchRowButton({ onSelect(result) }, modifier.fillMaxWidth()) {
        Row(
            modifier = rowPadding,
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            SearchTileView(result.tile)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
                NamePair(result.name, NamePairLook.result, marked = name)
                SearchResultMeta(result)
            }
            result.trailing?.let { JRText(it.text(), JRTextStyle.CaptionStrong, JRColor.TextLabel.color) }
        }
    }
}

@Composable
private fun SearchResultMeta(result: SearchResult) {
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt6),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        for (line in result.lines) LineChip(line)
        JRText(result.meta.resolved(), JRTextStyle.Meta, JRColor.TextSecondary.color, fit = TextFit.oneLine)
    }
}

@Composable
fun RecentSearchRow(
    text: String,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    SearchRowButton({ onSelect(text) }, modifier.fillMaxWidth()) {
        Row(
            modifier = rowPadding,
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            SearchTileView(SearchTile.Recent)
            JRText(text, JRTextStyle.Placeholder, JRColor.Ink.color, Modifier.weight(1f).padding(end = Space.pt12))
        }
    }
}

@Composable
fun SearchSectionHeader(
    title: String,
    isLoading: Boolean = false,
    modifier: Modifier = Modifier,
) {
    Eyebrow(
        text = title,
        color = if (isLoading) JRColor.TextMuted.color else JRColor.TextSecondary.color,
        modifier =
            modifier
                .fillMaxWidth()
                .padding(start = Space.pt16, top = Space.pt14, end = Space.pt16, bottom = Space.pt4)
                .semantics { heading() },
    )
}

@Composable
fun SearchResultsList(
    query: String,
    groups: List<SearchGroup>,
    onSelect: (SearchResult) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth().background(JRColor.Surface.color)) {
        SearchStatusLine(searchSummary(groups.sumOf { it.results.size }, query))
        for (group in groups) {
            SearchSectionHeader(group.title)
            for (result in group.results) SearchResultRow(result, query, onSelect)
        }
    }
}

@Composable
fun RecentSearches(
    items: List<String>,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth().background(JRColor.Surface.color)) {
        SearchSectionHeader(stringResource(R.string.design_recent))
        for (item in items) RecentSearchRow(item, onSelect)
    }
}
