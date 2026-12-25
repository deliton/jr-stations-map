package net.sakurabit.japanstationmap.core.design

import android.content.Context
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.Easing
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.SpringSpec
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.pow

object Motion {
    const val SHIMMER_SECONDS = 1.2
    const val PULSE_SECONDS = 2.4
    const val SPIN_SECONDS = 0.8
    const val DRAW_SECONDS = 1.1
    const val STAGGER_SECONDS = 0.05
    const val RESTING_OPACITY = 0.25f
    const val PRESSED_OPACITY = 0.75f
    const val SPLASH_HOLD_MILLIS = 1400L

    val easeIn: Easing = CubicBezierEasing(0.42f, 0f, 1f, 1f)
    val easeOut: Easing = CubicBezierEasing(0f, 0f, 0.58f, 1f)
    val easeInOut: Easing = CubicBezierEasing(0.42f, 0f, 0.58f, 1f)
    val linear: Easing = LinearEasing

    fun <T> screen(): FiniteAnimationSpec<T> = bouncing(seconds = 0.45, bounce = 0.12)

    fun <T> snappy(): FiniteAnimationSpec<T> = bouncing(seconds = 0.3, bounce = 0.2)

    fun <T> follow(): FiniteAnimationSpec<T> = bouncing(seconds = 0.35, bounce = 0.0)

    fun <T> slide(): FiniteAnimationSpec<T> = bouncing(seconds = 0.3, bounce = 0.0)

    fun <T> fade(): FiniteAnimationSpec<T> = timed(seconds = 0.25, easing = easeInOut)

    fun <T> draw(): FiniteAnimationSpec<T> = timed(seconds = DRAW_SECONDS, easing = easeInOut)

    fun <T> respecting(
        reduceMotion: Boolean,
        animation: FiniteAnimationSpec<T>,
    ): FiniteAnimationSpec<T> = if (reduceMotion) fade() else animation

    fun staggerMillis(order: Int): Long = (maxOf(0, order) * STAGGER_SECONDS * 1000).toLong()

    fun <T> bouncing(
        seconds: Double,
        bounce: Double,
    ): SpringSpec<T> =
        spring(
            dampingRatio = (1 - bounce).toFloat(),
            stiffness = (2 * PI / seconds).pow(2).toFloat(),
        )

    fun <T> timed(
        seconds: Double,
        easing: Easing,
    ): FiniteAnimationSpec<T> = tween(durationMillis = (seconds * 1000).toInt(), easing = easing)
}

class ScreenTransition(
    val enter: EnterTransition,
    val exit: ExitTransition,
)

object Transitions {
    @Composable
    fun screen(): ScreenTransition {
        val lift = with(LocalDensity.current) { 16.dp.roundToPx() }
        return ScreenTransition(
            enter = fadeIn(Motion.screen()) + slideInVertically(Motion.screen()) { lift },
            exit = fadeOut(Motion.screen()),
        )
    }

    fun rise(animation: Boolean = true): ScreenTransition {
        if (!animation) return ScreenTransition(fadeIn(Motion.fade()), fadeOut(Motion.fade()))
        return ScreenTransition(
            enter = fadeIn(Motion.screen()) + slideInVertically(Motion.screen()) { it },
            exit = fadeOut(Motion.screen()) + slideOutVertically(Motion.screen()) { it },
        )
    }

    fun settle(): ScreenTransition =
        ScreenTransition(
            enter = fadeIn(Motion.fade()) + scaleIn(Motion.fade(), initialScale = 0.96f),
            exit = fadeOut(Motion.fade()) + scaleOut(Motion.fade(), targetScale = 0.96f),
        )
}

val LocalReduceMotion = compositionLocalOf<Boolean?> { null }

@Composable
fun reduceMotion(): Boolean = LocalReduceMotion.current ?: systemReducesMotion()

@Composable
private fun systemReducesMotion(): Boolean {
    val context = LocalContext.current.applicationContext ?: LocalContext.current
    var isReduced by remember(context) { mutableStateOf(animationsAreOff(context)) }
    DisposableEffect(context) {
        val observer =
            object : ContentObserver(Handler(Looper.getMainLooper())) {
                override fun onChange(selfChange: Boolean) {
                    isReduced = animationsAreOff(context)
                }
            }
        val setting = Settings.Global.getUriFor(Settings.Global.ANIMATOR_DURATION_SCALE)
        context.contentResolver.registerContentObserver(setting, false, observer)
        onDispose { context.contentResolver.unregisterContentObserver(observer) }
    }
    return isReduced
}

private fun animationsAreOff(context: Context): Boolean =
    Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
