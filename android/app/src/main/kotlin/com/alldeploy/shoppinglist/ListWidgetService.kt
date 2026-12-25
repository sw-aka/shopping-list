package com.alldeploy.shoppinglist

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject

class ListWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        ListRemoteViewsFactory(applicationContext)
}

private class ListRemoteViewsFactory(
    private val context: Context,
) : RemoteViewsService.RemoteViewsFactory {

    private var items = listOf<JSONObject>()

    override fun onCreate() = Unit

    override fun onDataSetChanged() {
        val array = Prefs.loadItems(context)
        // The widget shows active items only. Undo is in the header.
        items = (0 until array.length())
            .mapNotNull { array.optJSONObject(it) }
            .filterNot { it.optBoolean("done") }
    }

    override fun onDestroy() = Unit

    override fun getCount() = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val views = blankRow()
        val item = items.getOrNull(position) ?: return views
        val id = item.optString("id")
        val name = item.optString("name")
        views.setTextViewText(R.id.item_name, name)
        views.setContentDescription(
            R.id.item_body, context.getString(R.string.widget_tick, name)
        )
        views.setOnClickFillInIntent(
            R.id.item_body,
            Intent().apply {
                putExtra(ListWidgetProvider.EXTRA_ITEM_ID, id)
                putExtra(ListWidgetProvider.EXTRA_OP, ListWidgetProvider.OP_TOGGLE)
            }
        )
        return views
    }

    override fun getLoadingView(): RemoteViews = blankRow()

    private fun blankRow() = RemoteViews(context.packageName, R.layout.widget_item).also {
        val colors = WidgetColors(context)
        colors.setText(it, R.id.item_name)
        colors.setSub(it, R.id.item_check, "setColorFilter")
    }

    override fun getViewTypeCount() = 1

    override fun getItemId(position: Int) =
        items.getOrNull(position)?.optString("id")?.hashCode()?.toLong()
            ?: position.toLong()

    override fun hasStableIds() = true
}
