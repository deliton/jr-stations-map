package net.sakurabit.japanstationmap.core.design

import android.content.res.Resources
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.os.Build
import androidx.annotation.FontRes
import androidx.annotation.RequiresApi
import java.util.concurrent.ConcurrentHashMap
import androidx.compose.ui.text.font.Font as ComposeFont
import androidx.compose.ui.text.font.FontFamily as ComposeFontFamily

object JRFonts {
    private val families = ConcurrentHashMap<JRFace, ComposeFontFamily>()

    fun family(
        face: JRFace,
        resources: Resources,
    ): ComposeFontFamily =
        families.getOrPut(face) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ComposeFontFamily(typeface(face, resources))
            } else {
                ComposeFontFamily(ComposeFont(resource(face)))
            }
        }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun typeface(
        face: JRFace,
        resources: Resources,
    ): Typeface {
        val builder = Typeface.CustomFallbackBuilder(fontFamily(resource(face), resources))
        japanese(face)?.let { builder.addCustomFallback(fontFamily(resource(it), resources)) }
        return builder.setSystemFallback("sans-serif").build()
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun fontFamily(
        @FontRes id: Int,
        resources: Resources,
    ): FontFamily = FontFamily.Builder(Font.Builder(resources, id).build()).build()

    private fun japanese(face: JRFace): JRFace? =
        when (face) {
            JRFace.SpaceGroteskBold, JRFace.InterBold -> JRFace.NotoSansJPBold
            JRFace.SpaceGroteskMedium, JRFace.InterMedium, JRFace.InterSemiBold -> JRFace.NotoSansJPMedium
            else -> null
        }

    @FontRes
    private fun resource(face: JRFace): Int =
        when (face) {
            JRFace.SpaceGroteskMedium -> R.font.space_grotesk_medium
            JRFace.SpaceGroteskBold -> R.font.space_grotesk_bold
            JRFace.InterRegular -> R.font.inter_regular
            JRFace.InterMedium -> R.font.inter_medium
            JRFace.InterSemiBold -> R.font.inter_semi_bold
            JRFace.InterBold -> R.font.inter_bold
            JRFace.NotoSansJPMedium -> R.font.noto_sans_jp_medium
            JRFace.NotoSansJPBold -> R.font.noto_sans_jp_bold
        }
}
