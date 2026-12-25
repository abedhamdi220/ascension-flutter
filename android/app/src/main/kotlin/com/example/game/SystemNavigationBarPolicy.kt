package com.example.game

import android.graphics.Color
import android.os.Build
import android.view.Window
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat

/** API-aware policy for Android system navigation surfaces. */
internal object SystemNavigationBarPolicy {
    private const val LEGACY_NAVIGATION_BACKGROUND: Int = -15724268 // 0xFF101114

    internal data class NavigationBarAppearance(
        val color: Int,
        val lightIcons: Boolean,
    )

    /**
     * API 24–25 cannot draw dark navigation-bar icons. Keep the system bar
     * opaque and dark on those releases so its default white controls remain
     * accessible. API 26+ can switch icon appearance at runtime.
     */
    internal fun resolveNavigationBarAppearance(
        sdkInt: Int,
        isDark: Boolean,
    ): NavigationBarAppearance {
        return if (sdkInt < Build.VERSION_CODES.O) {
            NavigationBarAppearance(
                color = LEGACY_NAVIGATION_BACKGROUND,
                lightIcons = false,
            )
        } else {
            NavigationBarAppearance(
                color = Color.TRANSPARENT,
                lightIcons = !isDark,
            )
        }
    }

    /** Enables edge-to-edge and disables Android 10+ contrast scrims. */
    fun configureEdgeToEdge(window: Window) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
            window.isStatusBarContrastEnforced = false
        }
    }

    /** Applies the active app theme to Android's navigation bar. */
    fun applyNavigationBarTheme(window: Window, isDark: Boolean) {
        configureEdgeToEdge(window)

        val appearance = resolveNavigationBarAppearance(
            sdkInt = Build.VERSION.SDK_INT,
            isDark = isDark,
        )
        window.navigationBarColor = appearance.color
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.navigationBarDividerColor = Color.TRANSPARENT
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowInsetsControllerCompat(window, window.decorView)
                .isAppearanceLightNavigationBars = appearance.lightIcons
        }
    }
}
