package net.sakurabit.japanstationmap.core.design

import android.icu.text.ListFormatter
import android.icu.text.NumberFormat
import androidx.compose.runtime.Composable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.data.YearSpan
import java.util.Locale

@Composable
@ReadOnlyComposable
fun isJapanese(): Boolean = stringResource(R.string.design_language) == Locale.JAPANESE.language

@Composable
@ReadOnlyComposable
fun appLocale(): Locale =
    Locale
        .Builder()
        .setLanguage(stringResource(R.string.design_language))
        .setRegion(LocalConfiguration.current.locales[0].country)
        .build()

@Composable
@ReadOnlyComposable
fun LocalizedText.resolved(): String = resolved(isJapanese())

@Composable
@ReadOnlyComposable
fun LocalizedText.counterpart(): String = counterpart(isJapanese())

@Composable
@ReadOnlyComposable
fun YearSpan.text(): String {
    val end = end ?: return stringResource(R.string.design_year, start.toString())
    return stringResource(R.string.design_year_span, start.toString(), end.toString())
}

@Composable
@ReadOnlyComposable
fun TravelDistance.text(): String =
    when (this) {
        is TravelDistance.Meters -> length(value, "m")
        is TravelDistance.RoughKilometers -> stringResource(R.string.design_distance_rough, length(value, "km"))
        is TravelDistance.Walk -> stringResource(R.string.design_distance_minutes, minutes)
        is TravelDistance.InStation -> stringResource(R.string.design_distance_in_station)
        is TravelDistance.Stops -> pluralStringResource(R.plurals.design_distance_stops, count, count)
        is TravelDistance.Ferry -> stringResource(R.string.design_distance_ferry, minutes)
    }

@Composable
@ReadOnlyComposable
fun joined(distances: List<TravelDistance>): String {
    var text = ""
    for (distance in distances) {
        text += if (text.isEmpty()) distance.text() else " · ${distance.text()}"
    }
    return text
}

@Composable
@ReadOnlyComposable
fun joinedNames(names: List<String>): String = ListFormatter.getInstance(appLocale()).format(names)

@Composable
@ReadOnlyComposable
private fun length(
    value: Double,
    unit: String,
): String = "${NumberFormat.getNumberInstance(appLocale()).format(value)} $unit"
