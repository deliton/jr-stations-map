package net.sakurabit.japanstationmap.core.location

import org.junit.Assert.assertEquals
import org.junit.Test

class LocationAccessTest {
    @Test
    fun everySystemAnswerHasAnAccess() {
        val answers =
            mapOf(
                Triple(false, true, false) to LocationAccess.Undecided,
                Triple(false, false, false) to LocationAccess.Undecided,
                Triple(false, true, true) to LocationAccess.Denied,
                Triple(true, false, false) to LocationAccess.Denied,
                Triple(true, true, false) to LocationAccess.Allowed,
                Triple(true, true, true) to LocationAccess.Allowed,
            )
        for ((state, access) in answers) {
            assertEquals("$state", access, locationAccess(state.first, state.second, state.third))
        }
    }
}
