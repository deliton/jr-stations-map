package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import java.util.Locale
import net.sakurabit.japanstationmap.core.data.DatasetInfo
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.KeyValue
import net.sakurabit.japanstationmap.core.design.KeyValueList
import net.sakurabit.japanstationmap.core.design.LoadingView
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.SkeletonListCard
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.topInset

private const val SKELETON_ROWS = 4
private val titleTop = 64.dp

@Stable
class CreditsScreenState(private val store: StationStore?) {
    var dataset: Loadable<DatasetInfo> by mutableStateOf(Loadable.Loading)
        private set
    val scroll = ScrollState(initial = 0)

    suspend fun load() {
        if (dataset is Loadable.Loaded) return
        dataset = Loadable.from { store?.dataset() }
    }
}

@Composable
fun CreditsScreen(
    state: CreditsScreenState,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true
) {
    LaunchedEffect(state) { state.load() }
    ScreenChrome(
        onBack = onBack,
        modifier = modifier.fillMaxSize().background(JRColor.BgPage.color),
        kind = JRIconButtonKind.square
    ) {
        LoadingView(
            state = state.dataset,
            modifier = Modifier.fillMaxSize(),
            isAnimated = isAnimated,
            placeholder = {
                Box(Modifier.padding(top = topInset()).padding(Space.pt16).padding(top = Space.pt40)) {
                    SkeletonListCard(rows = SKELETON_ROWS)
                }
            }
        ) { CreditsShell(it, scroll = state.scroll) }
    }
}

@Composable
fun CreditsShell(dataset: DatasetInfo, modifier: Modifier = Modifier, scroll: ScrollState = rememberScrollState()) {
    val links = LocalUriHandler.current
    Column(
        modifier = modifier
            .fillMaxSize()
            .testTag("credits")
            .verticalScroll(scroll)
            .padding(top = topInset())
            .navigationBarsPadding()
            .padding(start = Space.pt16, top = titleTop, end = Space.pt16, bottom = Space.pt40),
        verticalArrangement = Arrangement.spacedBy(Space.pt12)
    ) {
        JRText(
            text = stringResource(R.string.about_title),
            style = JRTextStyle.TitlePage,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { heading() }
        )
        AppPageList(onOpen = { links.open(it) })
        SectionTitle(stringResource(R.string.about_sources), Modifier.padding(top = Space.pt20))
        JRText(stringResource(R.string.about_sources_body), JRTextStyle.Body, JRColor.TextSecondary.color)
        KeyValueList(CreditRows.of(dataset))
        JRText(
            text = stringResource(R.string.about_unofficial),
            style = JRTextStyle.Caption,
            color = JRColor.TextSecondary.color,
            modifier = Modifier.padding(top = Space.pt8).testTag("about.unofficial")
        )
    }
}

object CreditRows {
    private val japanese = DateTimeFormatter.ofPattern("y年M月d日", Locale.JAPANESE)
    private val english = DateTimeFormatter.ofPattern("d MMMM y", Locale.UK)

    fun of(dataset: DatasetInfo): List<KeyValue> {
        val fetched = dataset.fetchedOn?.let { KeyValue(LocalizedText("データ取得日", "Data fetched"), day(it)) }
        return DataSource.entries.map { it.credit } + listOfNotNull(fetched)
    }

    fun day(text: String): LocalizedText = try {
        val date = LocalDate.parse(text)
        LocalizedText(date.format(japanese), date.format(english))
    } catch (_: DateTimeParseException) {
        LocalizedText(text, text)
    }
}
