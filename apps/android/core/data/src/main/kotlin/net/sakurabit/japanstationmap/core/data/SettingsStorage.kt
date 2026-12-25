package net.sakurabit.japanstationmap.core.data

interface SettingsStorage {
    fun text(key: String): String?

    fun setText(key: String, value: String)

    fun flag(key: String): Boolean

    fun setFlag(key: String, value: Boolean)
}

class MemoryStorage : SettingsStorage {
    private val values = mutableMapOf<String, Any>()

    override fun text(key: String): String? = values[key] as? String

    override fun setText(key: String, value: String) {
        values[key] = value
    }

    override fun flag(key: String): Boolean = values[key] == true

    override fun setFlag(key: String, value: Boolean) {
        values[key] = value
    }
}
