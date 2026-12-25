package com.example.game

import android.app.Activity
import android.graphics.Color
import android.os.Build
import androidx.core.view.WindowInsetsControllerCompat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SystemNavigationBarPolicyTest {

    @Test
    fun api24And25UseOpaqueDarkFallbackBecauseLightNavIconsAreUnsupported() {
        for (sdk in listOf(24, 25)) {
            val appearance = SystemNavigationBarPolicy.resolveNavigationBarAppearance(
                sdkInt = sdk,
                isDark = false,
            )

            assertEquals(Color.rgb(16, 17, 20), appearance.color)
            assertFalse(appearance.lightIcons)
        }
    }

    @Test
    fun api26UsesTransparentBarAndThemeAwareLightIconsAtRuntime() {
        val light = SystemNavigationBarPolicy.resolveNavigationBarAppearance(
            sdkInt = 26,
            isDark = false,
        )
        val dark = SystemNavigationBarPolicy.resolveNavigationBarAppearance(
            sdkInt = 26,
            isDark = true,
        )

        assertEquals(Color.TRANSPARENT, light.color)
        assertTrue(light.lightIcons)
        assertEquals(Color.TRANSPARENT, dark.color)
        assertFalse(dark.lightIcons)
    }

    @Test
    fun api27AndNewerUseTransparentBarAndThemeAwareIcons() {
        for (sdk in listOf(27, 29, 34, 35, 36, 37)) {
            val light = SystemNavigationBarPolicy.resolveNavigationBarAppearance(
                sdkInt = sdk,
                isDark = false,
            )
            val dark = SystemNavigationBarPolicy.resolveNavigationBarAppearance(
                sdkInt = sdk,
                isDark = true,
            )

            assertEquals(Color.TRANSPARENT, light.color)
            assertTrue(light.lightIcons)
            assertEquals(Color.TRANSPARENT, dark.color)
            assertFalse(dark.lightIcons)
        }
    }

    @Test
    fun applyLightThemeMakesNavigationBarTransparentAndRequestsDarkIcons() {
        val controller = Robolectric.buildActivity(Activity::class.java).setup()
        try {
            val window = controller.get().window

            SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark = false)

            assertEquals(Color.TRANSPARENT, window.navigationBarColor)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                assertEquals(Color.TRANSPARENT, window.navigationBarDividerColor)
            }
            val windowInsets = WindowInsetsControllerCompat(window, window.decorView)
            assertTrue(windowInsets.isAppearanceLightNavigationBars)

            SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark = true)

            assertEquals(Color.TRANSPARENT, window.navigationBarColor)
            assertFalse(windowInsets.isAppearanceLightNavigationBars)
        } finally {
            controller.pause().stop().destroy()
        }
    }


    @Test
    @Config(sdk = [25])
    fun api25AppliesOpaqueDarkNavigationBarFallback() {
        val controller = Robolectric.buildActivity(Activity::class.java).setup()
        try {
            val window = controller.get().window

            SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark = false)

            assertEquals(Color.rgb(16, 17, 20), window.navigationBarColor)
        } finally {
            controller.pause().stop().destroy()
        }
    }

    @Test
    @Config(sdk = [26])
    fun api26AppliesLightNavigationIconsAtRuntime() {
        val controller = Robolectric.buildActivity(Activity::class.java).setup()
        try {
            val window = controller.get().window

            SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark = false)

            assertEquals(Color.TRANSPARENT, window.navigationBarColor)
            assertTrue(
                WindowInsetsControllerCompat(window, window.decorView)
                    .isAppearanceLightNavigationBars,
            )
        } finally {
            controller.pause().stop().destroy()
        }
    }

    @Test
    fun configureEdgeToEdgeDisablesThreeButtonContrastScrim() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return

        val controller = Robolectric.buildActivity(Activity::class.java).setup()
        try {
            val window = controller.get().window
            window.isNavigationBarContrastEnforced = true

            SystemNavigationBarPolicy.configureEdgeToEdge(window)

            assertFalse(window.isNavigationBarContrastEnforced)
        } finally {
            controller.pause().stop().destroy()
        }
    }
}
