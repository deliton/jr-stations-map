package net.sakurabit.japanstationmap

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.LifecycleResumeEffect
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LightStatusBar
import net.sakurabit.japanstationmap.core.design.LocalPhotoRetry
import net.sakurabit.japanstationmap.core.design.LocalPhotoStore
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.ScreenTransition
import net.sakurabit.japanstationmap.core.design.StatusMessage
import net.sakurabit.japanstationmap.core.design.StatusTexts
import net.sakurabit.japanstationmap.core.design.Transitions
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.feature.map.GroundMap
import net.sakurabit.japanstationmap.feature.places.LocalStillMap
import net.sakurabit.japanstationmap.feature.places.LocationPermissionScreen
import net.sakurabit.japanstationmap.feature.station.StationWarmUpPage

@Composable
fun RootScreen(model: AppModel, modifier: Modifier = Modifier) {
    val services = model.services
    LaunchedEffect(model.attempt) { model.start() }
    LifecycleResumeEffect(services) {
        services.photoRetry.again()
        onPauseOrDispose {}
    }
    val screen = Transitions.screen()
    val fade: FiniteAnimationSpec<Float> = Motion.respecting(reduceMotion(), Motion.screen())
    CompositionLocalProvider(
        LocalPhotoStore provides services.photos,
        LocalPhotoRetry provides services.photoRetry,
        LocalStillMap provides { camera, place -> GroundMap(camera.center, camera.zoom, place) }
    ) {
        AnimatedContent(
            targetState = model.phase,
            modifier = modifier.fillMaxSize().background(JRColor.InkSurface.color),
            transitionSpec = { enter(targetState, screen, fade) togetherWith exit(initialState, screen, fade) }
        ) { phase -> PhaseScreen(phase, model) }
    }
}

private fun enter(phase: AppPhase, screen: ScreenTransition, fade: FiniteAnimationSpec<Float>): EnterTransition =
    when (phase) {
        AppPhase.Splash -> fadeIn(fade)
        AppPhase.Failed -> Transitions.settle().enter
        AppPhase.Onboarding, AppPhase.Ready -> screen.enter
    }

private fun exit(phase: AppPhase, screen: ScreenTransition, fade: FiniteAnimationSpec<Float>): ExitTransition =
    when (phase) {
        AppPhase.Splash -> fadeOut(fade)
        AppPhase.Failed -> Transitions.settle().exit
        AppPhase.Onboarding, AppPhase.Ready -> screen.exit
    }

@Composable
private fun PhaseScreen(phase: AppPhase, model: AppModel) {
    when (phase) {
        AppPhase.Splash -> Opening(model)

        AppPhase.Onboarding -> {
            LightStatusBar()
            LocationPermissionScreen(
                onContinue = {
                    model.services.location.request()
                    model.finishOnboarding()
                }
            )
        }

        AppPhase.Ready -> AppNavigation(model)

        AppPhase.Failed -> Box(
            modifier = Modifier.fillMaxSize().background(JRColor.BgPage.color),
            contentAlignment = Alignment.Center
        ) { StatusMessage(StatusTexts.failed(), onRetry = model::retry) }
    }
}

@Composable
private fun Opening(model: AppModel) {
    LightStatusBar()
    Box(Modifier.fillMaxSize()) {
        model.warmUp?.let { StationWarmUpPage(it) }
        SplashScreen()
    }
}
