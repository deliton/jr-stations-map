package net.sakurabit.japanstationmap.feature.places

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.cardSurface
import net.sakurabit.japanstationmap.core.design.dividedFrom
import net.sakurabit.japanstationmap.core.design.isJapanese

enum class AppPage(val path: String, @param:StringRes val title: Int) {
    Privacy("privacy", R.string.about_privacy),
    Support("support", R.string.about_support)
    ;

    fun url(isJapanese: Boolean): String = "$SITE${if (isJapanese) "ja" else "en"}/$path"

    companion object {
        const val SITE = "https://japanstationmap.sakurabit.net/"
    }
}

@Composable
fun AppPageList(onOpen: (String) -> Unit, modifier: Modifier = Modifier) {
    val isJapanese = isJapanese()
    Column(modifier.cardSurface()) {
        for (page in AppPage.entries) {
            AppPageRow(
                page = page,
                onOpen = { onOpen(page.url(isJapanese)) },
                modifier = Modifier.dividedFrom(page != AppPage.entries.last())
            )
        }
    }
}

@Composable
private fun AppPageRow(page: AppPage, onOpen: () -> Unit, modifier: Modifier = Modifier) {
    val ink = JRColor.Ink.color
    PlainButton(onOpen, modifier.testTag("about.${page.path}")) {
        Row(
            modifier = Modifier.padding(vertical = Space.pt14, horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt14),
            verticalAlignment = Alignment.CenterVertically
        ) {
            JRText(stringResource(page.title), JRTextStyle.Button, ink, Modifier.weight(1f))
            JRIcon(JRIcons.ChevronRight, Size.iconMD, ink)
        }
    }
}
