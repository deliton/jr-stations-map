package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import android.content.pm.PackageManager
import org.robolectric.Shadows.shadowOf

fun Context.vulkan(isThere: Boolean) =
    shadowOf(packageManager).setSystemFeature(PackageManager.FEATURE_VULKAN_HARDWARE_VERSION, isThere)
