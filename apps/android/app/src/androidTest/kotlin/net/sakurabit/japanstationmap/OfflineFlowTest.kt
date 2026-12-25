package net.sakurabit.japanstationmap

import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.After
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class OfflineFlowTest {
    @get:Rule
    val phone = Phone()

    @Before
    fun cut() = phone.connect(isOn = false)

    @After
    fun join() = phone.connect(isOn = true)

    @Test
    fun withoutAConnectionTheMapKeepsItsMarksAndATapStillSelects() {
        phone.start()
        phone.see(MapLook.KYOTO, seconds = 30)
        phone.rest { phone.frame(MapLook.KYOTO) }
        MapLook(phone).checkMarks()
        phone.shoot("map-offline")
        phone.finger.tap(phone.frame(MapLook.NISHIOJI).center)
        phone.until("Nishioji is chosen") { phone.isSelected(MapLook.NISHIOJI) }
        phone.tap("map.sheet.open")
        phone.see("station.Q1071821")
        phone.shoot("station-offline")
    }
}
