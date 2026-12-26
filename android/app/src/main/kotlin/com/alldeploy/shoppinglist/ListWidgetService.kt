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

internal fun rowId(item: JSONObject) = item.optString("id").hashCode().toLong()

internal fun itemRow(context: Context, colors: WidgetColors, item: JSONObject): RemoteViews {
    val name = item.optString("name")
    val views = blankRow(context, colors)
    views.setTextViewText(R.id.item_name, name)
    views.setContentDescription(
        R.id.item_body, context.getString(R.string.widget_tick, name)
    )
    views.setOnClickFillInIntent(
        R.id.item_body,
        Intent().apply {
            putExtra(ListWidgetProvider.EXTRA_ITEM_ID, item.optString("id"))
            putExtra(ListWidgetProvider.EXTRA_OP, ListWidgetProvider.OP_TOGGLE)
        }
    )
    return views
}

private fun blankRow(context: Context, colors: WidgetColors) =
    RemoteViews(
        context.packageName,
        if (colors.fromResources) R.layout.widget_item_auto else R.layout.widget_item
    ).also {
        colors.setText(it, R.id.item_name)
        colors.setSub(it, R.id.item_check, "setColorFilter")
    }

private class ListRemoteViewsFactory(
    private val context: Context,
) : RemoteViewsService.RemoteViewsFactory {

    private var items = listOf<JSONObject>()

    override fun onCreate() = Unit

    override fun onDataSetChanged() {
        // The widget shows active items only. Undo is in the header.
        items = Prefs.loadItemList(context).filterNot { it.optBoolean("done") }
    }

    override fun onDestroy() = Unit

    override fun getCount() = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val colors = WidgetColors(context)
        val item = items.getOrNull(position) ?: return blankRow(context, colors)
        return itemRow(context, colors, item)
    }

    override fun getLoadingView(): RemoteViews = blankRow(context, WidgetColors(context))

    override fun getViewTypeCount() = 2

    override fun getItemId(position: Int) =
        items.getOrNull(position)?.let(::rowId) ?: position.toLong()

    override fun hasStableIds() = true
}
