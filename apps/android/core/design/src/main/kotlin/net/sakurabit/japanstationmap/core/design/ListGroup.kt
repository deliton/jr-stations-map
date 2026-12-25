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
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class ListItem(
    val title: LocalizedText,
    val subtitle: LocalizedText,
    val line: RailLine,
) {
    val id: String get() = title.japanese
}

@Composable
fun ListRow(
    item: ListItem,
    showsDivider: Boolean,
    onSelect: (ListItem) -> Unit,
    modifier: Modifier = Modifier,
) {
    PlainButton({ onSelect(item) }, modifier.fillMaxWidth().dividedFrom(showsDivider)) {
        Row(
            modifier = Modifier.padding(vertical = Space.pt14, horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt14),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            LineBar(item.line)
            TitlePair(
                title = item.title.resolved(),
                subtitle = item.subtitle.resolved(),
                colors = TitlePairColors(JRColor.Ink, JRColor.TextSecondary),
                modifier = Modifier.weight(1f).padding(end = Space.pt14),
            )
            JRIcon(JRIcons.ChevronRight, Size.iconMD, JRColor.Ink.color)
        }
    }
}

data class TitlePairColors(
    val title: JRColor,
    val subtitle: JRColor,
)

@Composable
fun TitlePair(
    title: String,
    subtitle: String,
    colors: TitlePairColors,
    modifier: Modifier = Modifier,
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
        JRText(title, JRTextStyle.Button, colors.title.color)
        JRText(subtitle, JRTextStyle.Caption, colors.subtitle.color)
    }
}

@Composable
fun ListCard(
    items: List<ListItem>,
    modifier: Modifier = Modifier,
    onSelect: (ListItem) -> Unit = {},
) {
    Column(modifier.cardSurface()) {
        for (item in items) ListRow(item, item != items.last(), onSelect)
    }
}

@Composable
fun ListGroup(
    title: String,
    items: List<ListItem>,
    modifier: Modifier = Modifier,
    note: LocalizedText? = null,
    onSelect: (ListItem) -> Unit = {},
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        SectionTitle(title, Modifier.padding(horizontal = Space.pt4))
        ListCard(items, onSelect = onSelect)
        if (note != null) {
            JRText(
                text = note.resolved(),
                style = JRTextStyle.Caption,
                color = JRColor.TextSecondary.color,
                modifier = Modifier.padding(horizontal = Space.pt4),
            )
        }
    }
}

data class NavCardStyle(
    val background: JRColor,
    val titles: TitlePairColors,
    val tile: JRColor,
    val tileIcon: JRColor,
    val chevron: JRColor,
) {
    companion object {
        val dark =
            NavCardStyle(
                background = JRColor.InkSurface,
                titles = TitlePairColors(JRColor.OnDark, JRColor.OnDarkMuted),
                tile = JRColor.History,
                tileIcon = JRColor.OnColored,
                chevron = JRColor.OnDark,
            )
        val light =
            NavCardStyle(
                background = JRColor.Surface,
                titles = TitlePairColors(JRColor.Ink, JRColor.TextSecondary),
                tile = JRColor.Sights,
                tileIcon = JRColor.OnSights,
                chevron = JRColor.Ink,
            )
    }
}

data class NavCardText(
    val title: String,
    val subtitle: String,
    val icon: JRIcons,
)

@Composable
fun NavCard(
    text: NavCardText,
    style: NavCardStyle,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    PlainButton(onClick, modifier.fillMaxWidth()) {
        Row(
            modifier =
                Modifier
                    .background(style.background.color, ContinuousShape(Radius.pt18))
                    .padding(Space.pt18),
            horizontalArrangement = Arrangement.spacedBy(Space.pt14),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconTile(
                look = IconTileLook(text.icon, Size.iconLG, style.tileIcon.color, style.tile.color),
                size = Size.tileLarge,
                shape = ContinuousShape(Radius.pt12),
            )
            TitlePair(text.title, text.subtitle, style.titles, Modifier.weight(1f).padding(end = Space.pt14))
            JRIcon(JRIcons.ChevronRight, Size.iconMD, style.chevron.color)
        }
    }
}
