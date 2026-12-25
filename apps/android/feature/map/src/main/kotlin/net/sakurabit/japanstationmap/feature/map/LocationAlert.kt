package net.sakurabit.japanstationmap.feature.map

import android.app.AlertDialog
import android.content.Context
import android.content.Intent
import android.location.LocationManager
import android.net.Uri
import android.provider.Settings
import android.view.ContextThemeWrapper
import androidx.annotation.StringRes
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.platform.LocalContext
import androidx.core.location.LocationManagerCompat
import net.sakurabit.japanstationmap.core.design.isDarkMode

data class AlertWords(@param:StringRes val title: Int, @param:StringRes val message: Int) {
    companion object {
        fun of(notice: LocationNotice): AlertWords = when (notice) {
            LocationNotice.Off -> AlertWords(R.string.map_location_off, R.string.map_location_off_message)

            LocationNotice.Far -> AlertWords(R.string.map_location_far, R.string.map_location_far_message)

            LocationNotice.Unknown ->
                AlertWords(R.string.map_location_unknown, R.string.map_location_unknown_message)
        }
    }
}

object LocationSettings {
    fun intent(context: Context): Intent {
        val manager = context.getSystemService(LocationManager::class.java)
        if (!LocationManagerCompat.isLocationEnabled(manager)) return Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
        val app = Uri.fromParts("package", context.packageName, null)
        return Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app)
    }
}

private const val LIGHT_ALERT = android.R.style.Theme_DeviceDefault_Light_Dialog_Alert
private const val DARK_ALERT = android.R.style.Theme_DeviceDefault_Dialog_Alert

@Composable
fun LocationAlert(notice: LocationNotice?, onDismiss: () -> Unit) {
    val context = LocalContext.current
    val dismiss by rememberUpdatedState(onDismiss)
    val style = if (isDarkMode()) DARK_ALERT else LIGHT_ALERT
    DisposableEffect(notice, context, style) {
        val dialog = notice?.let { alert(ContextThemeWrapper(context, style), it) { dismiss() } }
        dialog?.show()
        onDispose {
            dialog?.setOnDismissListener(null)
            dialog?.dismiss()
        }
    }
}

private fun alert(context: Context, notice: LocationNotice, onDismiss: () -> Unit): AlertDialog {
    val words = AlertWords.of(notice)
    val builder =
        AlertDialog
            .Builder(context, 0)
            .setTitle(words.title)
            .setMessage(words.message)
            .setNegativeButton(R.string.map_close, null)
            .setOnDismissListener { onDismiss() }
    if (notice == LocationNotice.Off) {
        builder.setPositiveButton(R.string.map_open_settings) { _, _ ->
            context.startActivity(LocationSettings.intent(context))
        }
    }
    return builder.create()
}
