package net.sakurabit.japanstationmap.core.location

import android.content.Context
import androidx.core.content.edit

interface PermissionMemory {
    var isRefused: Boolean
}

class StoredPermissionMemory(
    context: Context,
) : PermissionMemory {
    private val store = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    override var isRefused: Boolean
        get() = store.getBoolean(REFUSED, false)
        set(value) = store.edit { putBoolean(REFUSED, value) }

    private companion object {
        const val FILE = "location"
        const val REFUSED = "refused"
    }
}
