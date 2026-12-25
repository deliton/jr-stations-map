package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.CancellationException

@Suppress("TooGenericExceptionCaught")
suspend fun <Value> reading(read: suspend () -> Value): Value? =
    try {
        read()
    } catch (stop: CancellationException) {
        throw stop
    } catch (_: Exception) {
        null
    }
