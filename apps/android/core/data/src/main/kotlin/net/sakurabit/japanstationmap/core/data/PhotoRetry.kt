package net.sakurabit.japanstationmap.core.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

class PhotoRetry {
    private val rounds = MutableStateFlow(0)
    private var isOnline = true

    val round: StateFlow<Int> = rounds.asStateFlow()

    @Synchronized
    fun connectionChanged(isOnline: Boolean) {
        if (isOnline && !this.isOnline) again()
        this.isOnline = isOnline
    }

    fun again() = rounds.update { it + 1 }
}
