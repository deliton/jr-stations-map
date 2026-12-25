package net.sakurabit.japanstationmap.core.data

import android.content.Context
import android.content.SharedPreferences

class PreferencesStorage(private val preferences: SharedPreferences) : SettingsStorage {
    constructor(context: Context) : this(context.getSharedPreferences(FILE, Context.MODE_PRIVATE))

    override fun text(key: String): String? = preferences.getString(key, null)

    override fun setText(key: String, value: String) = preferences.edit().putString(key, value).apply()

    override fun flag(key: String): Boolean = preferences.getBoolean(key, false)

    override fun setFlag(key: String, value: Boolean) = preferences.edit().putBoolean(key, value).apply()

    private companion object {
        const val FILE = "settings"
    }
}
