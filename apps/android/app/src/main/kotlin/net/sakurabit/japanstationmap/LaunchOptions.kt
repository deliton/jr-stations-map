package net.sakurabit.japanstationmap

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.Duration.Companion.seconds
import net.sakurabit.japanstationmap.core.design.Motion

data class LaunchOptions(
    val splashHold: Duration = Motion.SPLASH_HOLD_MILLIS.milliseconds,
    val drawsPhotos: Boolean = false,
    val showsPlaybook: Boolean = false,
    val route: Route? = null
) {
    companion object {
        const val PLAYBOOK = "playbook"
        const val ROUTE = "route"
        const val SKIP_SPLASH = "skipSplash"
        const val SPLASH_SECONDS = "splashSeconds"
        const val DRAWN_PHOTOS = "drawnPhotos"

        fun of(context: Context, intent: Intent?): LaunchOptions {
            val isDebuggable = context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
            return of(intent?.extras?.takeIf { isDebuggable })
        }

        fun of(extras: Bundle?): LaunchOptions {
            val usual = LaunchOptions()
            if (extras == null) return usual
            return LaunchOptions(
                splashHold = splashHold(extras) ?: usual.splashHold,
                drawsPhotos = extras.getBoolean(DRAWN_PHOTOS),
                showsPlaybook = extras.getBoolean(PLAYBOOK),
                route = extras.getString(ROUTE)?.let(Route::of)
            )
        }

        private fun splashHold(extras: Bundle): Duration? = when {
            extras.getBoolean(SKIP_SPLASH) -> Duration.ZERO
            extras.containsKey(SPLASH_SECONDS) -> extras.getFloat(SPLASH_SECONDS).toDouble().seconds
            else -> null
        }
    }
}
