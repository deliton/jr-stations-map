package net.sakurabit.japanstationmap

import android.content.Context
import android.location.Location
import android.location.LocationManager
import android.location.provider.ProviderProperties
import android.os.SystemClock
import kotlin.concurrent.fixedRateTimer
import net.sakurabit.japanstationmap.core.data.Coordinate

class StandIn(context: Context, private val place: Coordinate) : AutoCloseable {
    private val manager = context.getSystemService(LocationManager::class.java)
    private val clock = run {
        manager.addTestProvider(PROVIDER, ProviderProperties.Builder().build())
        manager.setTestProviderEnabled(PROVIDER, true)
        fixedRateTimer(daemon = true, period = 1_000) { manager.setTestProviderLocation(PROVIDER, here()) }
    }

    private fun here() = Location(PROVIDER).apply {
        latitude = place.latitude
        longitude = place.longitude
        accuracy = 10f
        time = System.currentTimeMillis()
        elapsedRealtimeNanos = SystemClock.elapsedRealtimeNanos()
    }

    override fun close() {
        clock.cancel()
        manager.removeTestProvider(PROVIDER)
    }

    private companion object {
        const val PROVIDER = LocationManager.FUSED_PROVIDER
    }
}
