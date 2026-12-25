package net.sakurabit.japanstationmap.core.data

import kotlin.coroutines.cancellation.CancellationException

sealed interface Loadable<out Value : Any> {
    data object Loading : Loadable<Nothing>

    data class Loaded<Value : Any>(override val value: Value) : Loadable<Value>

    data object Missing : Loadable<Nothing>

    data object Failed : Loadable<Nothing>

    val value: Value? get() = null

    companion object {
        suspend fun <Value : Any> from(load: suspend () -> Value?): Loadable<Value> =
            try {
                load()?.let { Loaded(it) } ?: Missing
            } catch (cancellation: CancellationException) {
                throw cancellation
            } catch (_: Exception) {
                Failed
            }
    }
}
