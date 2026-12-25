package net.sakurabit.japanstationmap.core.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class RecentSearchStoreTest {
    @Test
    fun newestFirstWithoutRepeatsAndCapped() {
        val storage = MemoryStorage()
        val store = RecentSearchStore(storage)
        for (text in listOf("a", "b", "Kyōto", "c", "d", "e", "kyoto ", "  ")) store.add(text)
        assertEquals(listOf("kyoto", "e", "d", "c", "b"), store.items.value)
        assertEquals(store.items.value, RecentSearchStore(storage).items.value)
    }

    @Test
    fun aVoicedKanaIsAnotherWord() {
        val store = RecentSearchStore(MemoryStorage())
        for (text in listOf("かき", "がき", "カキ")) store.add(text)
        assertEquals(listOf("カキ", "がき", "かき"), store.items.value)
    }

    @Test
    fun aDamagedListStartsEmpty() {
        for (text in listOf("not json [", "{}", "3", "[[1]]")) {
            val storage = MemoryStorage().apply { setText(RecentSearchStore.KEY, text) }
            assertTrue(text, RecentSearchStore(storage).items.value.isEmpty())
        }
    }

    @Test
    fun theLocationChoiceIsRemembered() {
        val storage = MemoryStorage()
        assertTrue(!AppSettings(storage).hasChosenLocation)
        AppSettings(storage).hasChosenLocation = true
        assertTrue(AppSettings(storage).hasChosenLocation)
    }
}
