package com.nextrep.nextrep.widget

/**
 * Roboto's advance widths (em) for printable ASCII, read from the fonts of
 * the Android 8.0 emulator image (`/system/fonts/Roboto-Regular.ttf` and
 * `Roboto-Bold.ttf`), and its line metrics (hhea ascent 0.928, descent
 * 0.244; head yMax 1.056, yMin 0.271). Scaled linearly by [fontScale], as
 * Android 7–13 scale text (Android 14+ scales large text less, so these
 * are the worst case). No kerning.
 */
internal class RobotoMetrics(
    private val fontScale: Float,
    /** Text size in dp for a size in sp: linear unless given (see [nonLinear2x]). */
    private val dp: (Float) -> Float = { it * fontScale },
) : TextMetrics {
    private fun advance(c: Char, bold: Boolean): Float = when {
        c.code in 32..126 -> (if (bold) BOLD else REGULAR)[c.code - 32]
        c == '\u00A0' -> if (bold) 0.249f else 0.248f // as the space
        c == '·' -> if (bold) 0.301f else 0.261f
        else -> 0.7f // ✓ and anything else: a wide fallback glyph
    }

    override fun width(text: String, sp: Float, bold: Boolean): Float =
        text.sumOf { advance(it, bold).toDouble() }.toFloat() * dp(sp)

    // As FontMetricsInt rounds them, plus a pixel of rounding at 2.625 px/dp.
    override fun lineHeight(sp: Float): Float = 1.327f * dp(sp) + 0.5f

    override fun lineStep(sp: Float): Float = 1.172f * dp(sp) + 0.4f

    companion object {
        private val REGULAR = floatArrayOf(
            0.248f, 0.258f, 0.320f, 0.616f, 0.562f, 0.732f, 0.622f, 0.175f, 0.342f, 0.348f,
            0.431f, 0.567f, 0.197f, 0.276f, 0.264f, 0.413f, 0.562f, 0.562f, 0.562f, 0.562f,
            0.562f, 0.562f, 0.562f, 0.562f, 0.562f, 0.562f, 0.242f, 0.211f, 0.508f, 0.549f,
            0.523f, 0.473f, 0.898f, 0.652f, 0.623f, 0.651f, 0.656f, 0.568f, 0.553f, 0.681f,
            0.713f, 0.272f, 0.552f, 0.627f, 0.539f, 0.873f, 0.713f, 0.688f, 0.631f, 0.688f,
            0.616f, 0.594f, 0.597f, 0.648f, 0.637f, 0.887f, 0.627f, 0.601f, 0.599f, 0.265f,
            0.411f, 0.265f, 0.418f, 0.451f, 0.309f, 0.544f, 0.562f, 0.523f, 0.564f, 0.530f,
            0.348f, 0.562f, 0.551f, 0.243f, 0.239f, 0.507f, 0.243f, 0.877f, 0.552f, 0.570f,
            0.562f, 0.568f, 0.339f, 0.516f, 0.327f, 0.551f, 0.484f, 0.751f, 0.496f, 0.473f,
            0.496f, 0.338f, 0.244f, 0.338f, 0.680f,
        )
        private val BOLD = floatArrayOf(
            0.249f, 0.272f, 0.321f, 0.596f, 0.574f, 0.738f, 0.656f, 0.162f, 0.351f, 0.353f,
            0.454f, 0.546f, 0.245f, 0.388f, 0.291f, 0.374f, 0.574f, 0.574f, 0.574f, 0.574f,
            0.574f, 0.574f, 0.574f, 0.574f, 0.574f, 0.574f, 0.282f, 0.262f, 0.509f, 0.572f,
            0.517f, 0.498f, 0.895f, 0.673f, 0.638f, 0.655f, 0.650f, 0.562f, 0.548f, 0.681f,
            0.707f, 0.292f, 0.559f, 0.635f, 0.542f, 0.876f, 0.707f, 0.690f, 0.646f, 0.690f,
            0.638f, 0.615f, 0.619f, 0.658f, 0.654f, 0.875f, 0.636f, 0.619f, 0.606f, 0.278f,
            0.422f, 0.278f, 0.438f, 0.447f, 0.331f, 0.536f, 0.563f, 0.522f, 0.564f, 0.541f,
            0.358f, 0.571f, 0.560f, 0.265f, 0.260f, 0.534f, 0.265f, 0.866f, 0.560f, 0.565f,
            0.563f, 0.565f, 0.365f, 0.515f, 0.338f, 0.560f, 0.506f, 0.735f, 0.509f, 0.502f,
            0.509f, 0.331f, 0.253f, 0.331f, 0.649f,
        )

        private val FROM_SP = floatArrayOf(8f, 10f, 12f, 14f, 18f, 20f, 24f, 30f, 100f)
        private val TO_DP_2X = floatArrayOf(16f, 20f, 24f, 26f, 30f, 34f, 36f, 38f, 100f)

        /**
         * A 200 % font scale as Android 14+ applies it, modelled on AOSP's
         * non-linear table (FontScaleConverterFactory) and interpolated
         * linearly: 12 sp is doubled, 15–19 sp grow about 1.7–1.8 times.
         * What matters for the tests is that small text grows more than
         * the titles do.
         */
        fun nonLinear2x() = RobotoMetrics(2f) { sp ->
            val k = FROM_SP.indexOfFirst { it >= sp }.coerceAtLeast(1)
            val t = (sp - FROM_SP[k - 1]) / (FROM_SP[k] - FROM_SP[k - 1])
            TO_DP_2X[k - 1] + t * (TO_DP_2X[k] - TO_DP_2X[k - 1])
        }
    }
}
