package net.sakurabit.japanstationmap.core.data

class AppSettings(private val storage: SettingsStorage) {
    var hasChosenLocation: Boolean
        get() = storage.flag(LOCATION_CHOSEN_KEY)
        set(value) = storage.setFlag(LOCATION_CHOSEN_KEY, value)

    companion object {
        const val LOCATION_CHOSEN_KEY = "onboarding.locationChosen"
    }
}
