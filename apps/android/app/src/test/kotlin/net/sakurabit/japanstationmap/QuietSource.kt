package net.sakurabit.japanstationmap

import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationEvent
import net.sakurabit.japanstationmap.core.location.LocationSource

object QuietSource : LocationSource {
    override val access = LocationAccess.Undecided
    override var onEvent: ((LocationEvent) -> Unit)? = null

    override fun ask() = Unit

    override fun start() = Unit

    override fun stop() = Unit
}
