package net.sakurabit.japanstationmap.core.location

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds

class LocationModel(
    private val source: LocationSource,
    private val scope: CoroutineScope,
    private val patience: Duration = 10.seconds,
) {
    var access by mutableStateOf(source.access)
        private set
    var fix by mutableStateOf<UserFix?>(null)
        private set
    var failures by mutableIntStateOf(0)
        private set
    private var isWatching = false
    private var overdue: Job? = null

    init {
        source.onEvent = ::receive
    }

    fun request() {
        if (access == LocationAccess.Undecided) source.ask()
        start()
    }

    fun start() {
        isWatching = true
        resume()
    }

    fun stop() {
        isWatching = false
        overdue?.cancel()
        source.stop()
    }

    fun receive(event: LocationEvent) {
        when (event) {
            is LocationEvent.Access -> change(event.access)
            is LocationEvent.Fix -> keep(event.fix)
            LocationEvent.Failure -> failures += 1
        }
    }

    private fun keep(next: UserFix) {
        overdue?.cancel()
        if (next.changes(fix)) fix = next
    }

    private fun change(next: LocationAccess) {
        access = next
        if (next != LocationAccess.Allowed) {
            fix = null
            overdue?.cancel()
        }
        resume()
    }

    private fun resume() {
        if (!isWatching || access != LocationAccess.Allowed) return
        source.start()
        expectFix()
    }

    private fun expectFix() {
        overdue?.cancel()
        if (fix != null) return
        overdue =
            scope.launch {
                delay(patience)
                receive(LocationEvent.Failure)
            }
    }
}
