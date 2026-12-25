package com.alldeploy.shoppinglist

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/** SharedPreferences used by Flutter and the home-screen widget. */
object Prefs {
    private const val FILE = "shopping_list_store"

    const val KEY_LIST = "list_json"
    const val KEY_THEME_MODE = "theme_mode"
    const val KEY_THEME_PALETTE = "theme_palette"
    const val KEY_THEME_ACCENT = "theme_accent"
    const val KEY_THEME_ACCENT_DARK = "theme_accent_dark"
    const val KEY_UNDO = "undo_ids"
    const val KEY_ROW_SOURCE = "widget_row_source"

    const val UNDO_LIMIT = 3

    const val DEFAULT_ACCENT = 0xFF226A4C.toInt()
    const val DEFAULT_ACCENT_DARK = 0xFF8ED5B0.toInt()

    fun get(context: Context): SharedPreferences =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun rowSource(context: Context) = get(context).getInt(KEY_ROW_SOURCE, 0)

    fun setRowSource(context: Context, service: Boolean) {
        val last = rowSource(context)
        if ((last % 2 == 1) == service) return
        get(context).edit().putInt(KEY_ROW_SOURCE, last + 1).apply()
    }

    fun loadItems(context: Context): JSONArray {
        val raw = get(context).getString(KEY_LIST, null) ?: return JSONArray()
        return try {
            JSONObject(raw).optJSONArray("items") ?: JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }
    }

    fun loadItemList(context: Context): MutableList<JSONObject> {
        val items = loadItems(context)
        return (0 until items.length()).mapNotNull { items.optJSONObject(it) }
            .sortedBy { it.optBoolean("done") }.toMutableList()
    }

    fun insertActive(list: MutableList<JSONObject>, item: JSONObject, at: Int? = null) {
        val activeCount = list.count { !it.optBoolean("done") }
        list.add((at ?: activeCount).coerceIn(0, activeCount), item)
    }

    fun tick(list: MutableList<JSONObject>, index: Int) =
        insertActive(list, list.removeAt(index).put("done", true).put("at", index))

    fun untick(list: MutableList<JSONObject>, index: Int) {
        val item = list.removeAt(index).put("done", false)
        insertActive(list, item, (item.remove("at") as? Number)?.toInt())
    }

    fun saveItems(context: Context, items: List<JSONObject>) {
        val json = JSONObject().put("items", JSONArray(items)).toString()
        get(context).edit().putString(KEY_LIST, json).apply()
    }

    /** Undo ids are stored most recent first. */
    fun loadUndoIds(context: Context): MutableList<String> {
        val raw = get(context).getString(KEY_UNDO, null) ?: return mutableListOf()
        return try {
            val array = JSONArray(raw)
            MutableList(array.length()) { array.getString(it) }
        } catch (_: Exception) {
            mutableListOf()
        }
    }

    fun saveUndoIds(context: Context, ids: List<String>) {
        get(context).edit()
            .putString(KEY_UNDO, JSONArray(ids.take(UNDO_LIMIT)).toString())
            .apply()
    }

    fun pushUndoId(context: Context, id: String) {
        val ids = loadUndoIds(context)
        ids.remove(id)
        ids.add(0, id)
        saveUndoIds(context, ids)
    }

    fun accent(context: Context, dark: Boolean): Int {
        val prefs = get(context)
        if (!prefs.contains(KEY_THEME_ACCENT)) {
            return if (dark) DEFAULT_ACCENT_DARK else DEFAULT_ACCENT
        }
        val light = prefs.getInt(KEY_THEME_ACCENT, DEFAULT_ACCENT)
        return if (dark) prefs.getInt(KEY_THEME_ACCENT_DARK, light) else light
    }

    /** Stored theme mode: system, light, or dark. */
    fun themeMode(context: Context): String =
        get(context).getString(KEY_THEME_MODE, "system") ?: "system"
}
