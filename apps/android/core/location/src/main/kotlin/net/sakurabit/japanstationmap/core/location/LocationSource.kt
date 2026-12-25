package net.sakurabit.japanstationmap.core.location

enum class LocationAccess {
    Undecided,
    Denied,
    Allowed,
}

sealed interface LocationEvent {
    data class Access(val access: LocationAccess) : LocationEvent

    data class Fix(val fix: UserFix) : LocationEvent

    data object Failure : LocationEvent
}

interface LocationSource {
    val access: LocationAccess
    var onEvent: ((LocationEvent) -> Unit)?

    fun ask()

    fun start()

    fun stop()
}

fun locationAccess(
    isGranted: Boolean,
    isEnabled: Boolean,
    isRefused: Boolean,
): LocationAccess =
    when {
        isGranted && isEnabled -> LocationAccess.Allowed
        isGranted || isRefused -> LocationAccess.Denied
        else -> LocationAccess.Undecided
    }
