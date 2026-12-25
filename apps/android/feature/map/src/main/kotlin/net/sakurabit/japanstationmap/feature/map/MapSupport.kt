package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import android.content.pm.PackageManager

object MapSupport {
    fun isThere(context: Context): Boolean =
        context.packageManager.hasSystemFeature(PackageManager.FEATURE_VULKAN_HARDWARE_VERSION)
}
