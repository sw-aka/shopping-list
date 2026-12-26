package com.alldeploy.shoppinglist

import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.view.View
import android.widget.RemoteViews

class WidgetColors(private val context: Context) {
    companion object {
        private const val TEXT_LIGHT = 0xFF1B1B1B.toInt()
        private const val TEXT_DARK = 0xFFECECEC.toInt()
        private const val SUB_LIGHT = 0xFF5F6360.toInt()
        private const val SUB_DARK = 0xFFA9ACA9.toInt()
    }

    private val mode = Prefs.themeMode(context)

    val dark: Boolean = when (mode) {
        "dark" -> true
        "light" -> false
        else -> (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
    }

    val fromResources = mode == "system" && Build.VERSION.SDK_INT < Build.VERSION_CODES.S

    val background = when (mode) {
        "dark" -> R.drawable.widget_bg_dark
        "light" -> R.drawable.widget_bg_light
        else -> R.drawable.widget_bg
    }

    val text = if (dark) TEXT_DARK else TEXT_LIGHT
    val sub = if (dark) SUB_DARK else SUB_LIGHT
    val accent = Prefs.accent(context, dark)

    fun setText(views: RemoteViews, id: Int) =
        set(views, id, "setTextColor", text, TEXT_LIGHT, TEXT_DARK)

    fun setSub(views: RemoteViews, id: Int, method: String = "setTextColor") =
        set(views, id, method, sub, SUB_LIGHT, SUB_DARK)

    fun setAccent(views: RemoteViews, id: Int, nightId: Int) {
        val light = Prefs.accent(context, false)
        val night = Prefs.accent(context, true)
        if (fromResources) {
            views.setInt(id, "setColorFilter", light)
            views.setInt(nightId, "setColorFilter", night)
        } else {
            set(views, id, "setColorFilter", accent, light, night)
            views.setViewVisibility(id, View.VISIBLE)
            views.setViewVisibility(nightId, View.GONE)
        }
    }

    private fun set(
        views: RemoteViews, id: Int, method: String, now: Int, light: Int, night: Int
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && mode == "system") {
            views.setColorInt(id, method, light, night)
        } else if (!fromResources) {
            views.setInt(id, method, now)
        }
    }
}
