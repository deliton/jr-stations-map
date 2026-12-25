package net.sakurabit.japanstationmap.core.location

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Looper
import android.os.SystemClock
import androidx.core.content.ContextCompat
import androidx.core.location.LocationListenerCompat
import androidx.core.location.LocationManagerCompat
import androidx.core.location.LocationRequestCompat
import net.sakurabit.japanstationmap.core.data.Coordinate

class PlatformLocationSource(
    private val context: Context,
    private val memory: PermissionMemory = StoredPermissionMemory(context),
) : LocationSource {
    private val manager = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val filter = FixFilter(SystemClock::elapsedRealtime)
    private val listener = Listener()
    private var isStarted = false
    var asker: ((Array<String>) -> Unit)? = null
    override var onEvent: ((LocationEvent) -> Unit)? = null

    val isGranted: Boolean
        get() = PERMISSIONS.any(::holds)

    override val access: LocationAccess
        get() = locationAccess(isGranted, LocationManagerCompat.isLocationEnabled(manager), memory.isRefused)

    override fun ask() {
        asker?.invoke(PERMISSIONS)
    }

    fun answer(answers: Map<String, Boolean>) {
        if (answers.isEmpty()) return
        memory.isRefused = answers.values.none { it }
        refresh()
    }

    fun refresh() {
        onEvent?.invoke(LocationEvent.Access(access))
    }

    @SuppressLint("MissingPermission")
    override fun start() {
        if (isStarted || !isGranted) return
        val providers = providers()
        isStarted = providers.isNotEmpty()
        providers.mapNotNull(manager::getLastKnownLocation).minByOrNull(::age)?.let(::send)
        for (provider in providers) {
            LocationManagerCompat.requestLocationUpdates(manager, provider, REQUEST, listener, Looper.getMainLooper())
        }
    }

    override fun stop() {
        isStarted = false
        filter.forget()
        manager.removeUpdates(listener)
    }

    private fun providers(): List<String> {
        val known = manager.allProviders
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && LocationManager.FUSED_PROVIDER in known) {
            return listOf(LocationManager.FUSED_PROVIDER)
        }
        val exact = LocationManager.GPS_PROVIDER.takeIf { holds(Manifest.permission.ACCESS_FINE_LOCATION) }
        return listOfNotNull(exact, LocationManager.NETWORK_PROVIDER).filter { it in known }
    }

    private fun holds(permission: String): Boolean =
        ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

    private fun send(location: Location) {
        val reading =
            LocationReading(
                coordinate = Coordinate(location.latitude, location.longitude),
                accuracyMeters = location.accuracy.toDouble().takeIf { location.hasAccuracy() },
                ageSeconds = age(location),
            )
        val fix = UserFix.from(reading)?.takeIf(filter::admits) ?: return
        onEvent?.invoke(LocationEvent.Fix(fix))
    }

    private fun age(location: Location): Double =
        (SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos) / NANOS_PER_SECOND

    private inner class Listener : LocationListenerCompat {
        override fun onLocationChanged(location: Location) = send(location)

        override fun onProviderEnabled(provider: String) = refresh()

        override fun onProviderDisabled(provider: String) = refresh()
    }

    private companion object {
        const val NANOS_PER_SECOND = 1e9
        const val INTERVAL_MILLIS = 1_000L
        val PERMISSIONS =
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        val REQUEST: LocationRequestCompat =
            LocationRequestCompat
                .Builder(INTERVAL_MILLIS)
                .setQuality(LocationRequestCompat.QUALITY_HIGH_ACCURACY)
                .build()
    }
}
