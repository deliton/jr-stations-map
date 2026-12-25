package net.sakurabit.japanstationmap.core.data

import android.content.res.Configuration
import java.util.Locale

val Configuration.phoneLanguages: List<Locale>
    get() = List(locales.size()) { locales[it] }

val Configuration.stationLanguage: StationLanguage
    get() = StationLanguage.preferred(phoneLanguages.map { it.toLanguageTag() })

val Configuration.appLocale: Locale
    get() = AppLanguage.locale(phoneLanguages)
