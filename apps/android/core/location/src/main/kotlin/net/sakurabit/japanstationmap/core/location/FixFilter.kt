package net.sakurabit.japanstationmap.core.location

class FixFilter(
    private val now: () -> Long,
) {
    private var best: UserFix? = null
    private var bestAt = 0L

    fun admits(fix: UserFix): Boolean {
        val held = best
        val isRecent = now() - bestAt < HOLD_MILLIS
        if (held != null && isRecent && fix.accuracyMeters > held.accuracyMeters * ROUGHER) return false
        best = fix
        bestAt = now()
        return true
    }

    fun forget() {
        best = null
    }

    companion object {
        const val HOLD_MILLIS = 15_000L
        const val ROUGHER = 3.0
    }
}
