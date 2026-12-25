package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics

@Composable
fun ComponentCatalog(modifier: Modifier = Modifier, previews: List<JRPreview> = DesignPreviews.all) {
    var query by rememberSaveable { mutableStateOf("") }
    var isEditing by rememberSaveable { mutableStateOf(false) }
    val isJapanese = isJapanese()
    val shown = JRPreview.matching(previews, query).filter { isJapanese || !it.isJapanese }
    Column(modifier.fillMaxSize().background(JRColor.BgPage.color).safeDrawingPadding()) {
        SearchField(
            state = SearchFieldState(query, isEditing),
            actions = SearchFieldActions(onText = { query = it }, onEditing = { isEditing = it }),
            modifier = Modifier.padding(Space.pt16),
            placeholder = "Search components"
        )
        LazyColumn(
            modifier = Modifier.testTag("playbook.list"),
            contentPadding = PaddingValues(bottom = Space.pt32),
            verticalArrangement = Arrangement.spacedBy(Space.pt24)
        ) {
            items(shown, key = { it.name }) { CatalogEntry(it) }
        }
    }
}

@Composable
private fun CatalogEntry(preview: JRPreview) {
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
        JRText(
            text = preview.name,
            style = JRTextStyle.Term,
            color = JRColor.Ink.color,
            modifier =
                Modifier
                    .padding(horizontal = Space.pt16)
                    .testTag("playbook.${preview.name}")
                    .semantics { heading() }
        )
        preview.content()
    }
}
