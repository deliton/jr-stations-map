package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.sp

object LineBreaks {
    private const val OPPORTUNITY = "\u200B"
    private val hyphen = Regex("(?<=\\p{L}-)(?=\\p{L})")

    fun apply(text: CharSequence): Boolean = hyphen.containsMatchIn(text)

    fun afterHyphens(text: AnnotatedString): AnnotatedString =
        buildAnnotatedString {
            var start = 0
            for (match in hyphen.findAll(text)) {
                append(text.subSequence(start, match.range.first))
                withStyle(SpanStyle(letterSpacing = 0.sp)) { append(OPPORTUNITY) }
                start = match.range.first
            }
            append(text.subSequence(start, text.length))
        }
}
