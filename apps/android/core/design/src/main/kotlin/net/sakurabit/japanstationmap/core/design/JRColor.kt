package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.graphics.Color

val LocalDarkMode = compositionLocalOf<Boolean?> { null }

@Composable
@ReadOnlyComposable
fun isDarkMode(): Boolean = LocalDarkMode.current ?: isSystemInDarkTheme()

enum class JRColor(
    val token: String,
    val light: Long,
    val dark: Long = light,
) {
    BgPage("bg-page", 0xFFF4F6FB, 0xFF0B1220),
    Surface("surface", 0xFFFFFFFF, 0xFF121C30),
    SurfaceSunken("surface-sunken", 0xFFE3E8F1, 0xFF1C2842),
    SurfaceSecondary("surface-secondary", 0xFFEEF1F6, 0xFF1C2740),
    Divider("divider", 0xFFE8ECF3, 0xFF1C2842),
    ControlSubtle("control-subtle", 0xFFC9CFDA, 0xFF34425E),
    SkeletonHighlight("skeleton-highlight", 0xFFF4F6FB, 0xFF24314D),
    SkeletonBase("skeleton-base", 0xFFE3E8F1, 0xFF1C2842),
    Ink("ink", 0xFF0B1220, 0xFFF4F6FB),
    TextBody("text-body", 0xFF2A3347, 0xFFDCE3F0),
    TextLabel("text-label", 0xFF3B4559, 0xFFC2CADA),
    TextSecondary("text-secondary", 0xFF5A6478, 0xFFAEB8CB),
    TextMuted("text-muted", 0xFF616D85, 0xFF848FA5),
    PrimaryFill("primary-fill", 0xFF0B1220, 0xFFF4F6FB),
    OnPrimary("on-primary", 0xFFFFFFFF, 0xFF0B1220),
    Accent("accent", 0xFF2F80FF),
    AccentStrong("accent-strong", 0xFF0F6CFF),
    AccentTrack("accent-track", 0xFFC9D6F0, 0xFF1C2842),
    LocationHalo("location-halo", 0x592F80FF),
    History("history", 0xFFFF5A3C),
    HistoryText("history-text", 0xFFC8361C, 0xFFFF8A70),
    HistoryOnDark("history-on-dark", 0xFFFF8A70),
    Sights("sights", 0xFFF5A524),
    OnSights("on-sights", 0xFF0B1220),
    CategoryFood("category-food", 0xFF0FA394),
    CategoryMuseum("category-museum", 0xFFB04ADB),
    InkSurface("ink-surface", 0xFF0B1220),
    ChromeBorder("chrome-border", 0xFF34425E),
    ChromeButton("chrome-button", 0xFF1C2740),
    OnDark("on-dark", 0xFFF4F6FB),
    OnDarkSecondary("on-dark-secondary", 0xFFC2CADA),
    OnDarkMuted("on-dark-muted", 0xFFAEB8CB),
    OnDarkBody("on-dark-body", 0xFFD5DBE7),
    ChromeOverlay("chrome-overlay", 0xB20B1220),
    ChromeOverlayStrong("chrome-overlay-strong", 0xCC0B1220),
    ChromeScrim("chrome-scrim", 0xD10B1220),
    Floating("floating", 0xFFFFFFFF),
    OnFloating("on-floating", 0xFF0B1220),
    OnFloatingSecondary("on-floating-secondary", 0xFF5A6478),
    OnColored("on-color", 0xFFFFFFFF),
    PagerActive("pager-active", 0xFFFFFFFF),
    PagerInactive("pager-inactive", 0x80FFFFFF),
    MapBg("map-bg", 0xFF0E1626),
    MapBlock("map-block", 0xFF121C30),
    MapRoad("map-road", 0xFF1C2842),
    MapRoadLabel("map-road-label", 0xFF4A5874),
    MapWater("map-water", 0xFF173A60),
    MapWaterLabel("map-water-label", 0xFF4F7EB0),
    MapPark("map-park", 0xFF12291F),
    MapParkLabel("map-park-label", 0xFF3E7A5C),
    MapLabel("map-label", 0xFFDCE3F0),
    LineKyoto("line-kyoto", 0xFF1E88FF),
    LineKyotoStart("line-kyoto-start", 0xFF3AA8FF),
    LineKyotoEnd("line-kyoto-end", 0xFF1457E0),
    LineBiwako("line-biwako", 0xFF0FA394),
    LineSagano("line-sagano", 0xFFB04ADB),
    LineSaganoStart("line-sagano-start", 0xFFC964F0),
    LineSaganoEnd("line-sagano-end", 0xFF7B2CC9),
    LineNara("line-nara", 0xFFE8452C),
    LineNaraStart("line-nara-start", 0xFFFF7A3D),
    LineNaraEnd("line-nara-end", 0xFFD3222E),
    LineGakkentoshi("line-gakkentoshi", 0xFFF5A524),
    LineShinkansen("line-shinkansen", 0xFF0B1220),
    LineShinkansenDash("line-shinkansen-dash", 0xFFE6E9EF),
    LineCasing("line-casing", 0xFF0B1220),
    ShinkansenGlow("shinkansen-glow", 0xFF6FA4FF),
    ShinkansenWind("shinkansen-wind", 0xFF4F78C4, 0xFFFFFFFF),
    ShinkansenBeam("shinkansen-beam", 0xFF9CC4FF),
    ShinkansenBright("shinkansen-bright", 0xFFBFDBFF),
    ShinkansenRing("shinkansen-ring", 0xFF7FA6E8, 0xFFCFE3FF),
    ShinkansenRingGlow("shinkansen-ring-glow", 0xFF7FB2FF),
    ShinkansenNavy("shinkansen-navy", 0xFF1B3A80),
    ShinkansenStripe("shinkansen-stripe", 0xFF2F80FF),
    ShinkansenTagGlow("shinkansen-tag-glow", 0xFFA0C8FF),
    Timeline1("timeline-1", 0xFFFF5A3C),
    Timeline2("timeline-2", 0xFFF94B55),
    Timeline3("timeline-3", 0xFFEE3F70),
    Timeline4("timeline-4", 0xFFD9388E),
    Timeline5("timeline-5", 0xFFB43FB0),
    Timeline6("timeline-6", 0xFF8B4FD6),
    Timeline7("timeline-7", 0xFF5B66EE),
    Timeline8("timeline-8", 0xFF2F80FF),
    TimelineMid("timeline-mid", 0xFFA845C2),
    TimelineGlow("timeline-glow", 0x59A845C2),
    TimelineYear1("timeline-year-1", 0xFF9E3725, 0xFFFF5A3C),
    TimelineYear2("timeline-year-2", 0xFF9A2E34, 0xFFF94B55),
    TimelineYear3("timeline-year-3", 0xFF932745, 0xFFEE3F70),
    TimelineYear4("timeline-year-4", 0xFF862258, 0xFFDD4C99),
    TimelineYear5("timeline-year-5", 0xFF6F276D, 0xFFC05EBD),
    TimelineYear6("timeline-year-6", 0xFF563084, 0xFF9E6BDD),
    TimelineYear7("timeline-year-7", 0xFF383F93, 0xFF6F78F0),
    TimelineYear8("timeline-year-8", 0xFF1D4F9E, 0xFF2F80FF),
    PhotoPlaceholderStart("photo-placeholder-start", 0xFF6F8FB3),
    PhotoPlaceholderMid("photo-placeholder-mid", 0xFF3F5D80),
    PhotoPlaceholderEnd("photo-placeholder-end", 0xFF23344F);

    val color: Color
        @Composable
        @ReadOnlyComposable
        get() = resolve(isDarkMode())

    fun resolve(isDark: Boolean): Color = Color(argb(isDark))

    fun argb(isDark: Boolean): Int = (if (isDark) dark else light).toInt()
}
