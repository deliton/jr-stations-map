package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.TweenSpec
import androidx.compose.animation.core.tween

object StationMotion {
    const val ARRIVAL_PAUSE_MILLIS = 260L
    const val DISSOLVE_MILLIS = 240
    private const val TRAVEL_MILLIS = 360
    private const val GLIDE_MILLIS = 320
    private val easeInOut = CubicBezierEasing(0.42f, 0f, 0.58f, 1f)

    val travel: TweenSpec<Float> = tween(TRAVEL_MILLIS, easing = easeInOut)
    val glide: TweenSpec<Float> = tween(GLIDE_MILLIS, easing = easeInOut)
    val lateGlide: TweenSpec<Float> = tween(GLIDE_MILLIS, DISSOLVE_MILLIS, easeInOut)
    val dissolve: TweenSpec<Float> = tween(DISSOLVE_MILLIS, easing = easeInOut)
}
