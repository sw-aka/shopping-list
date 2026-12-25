package com.alldeploy.shoppinglist

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews

/** Widget taps update the shared store, which Flutter reloads on resume. */
class ListWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_ITEM = "com.alldeploy.shoppinglist.WIDGET_ITEM"
        const val ACTION_UNDO = "com.alldeploy.shoppinglist.WIDGET_UNDO"
        const val EXTRA_ITEM_ID = "item_id"
        const val EXTRA_OP = "op"
        const val OP_TOGGLE = "toggle"

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, ListWidgetProvider::class.java)
            )
            if (ids.isEmpty()) return
            for (id in ids) render(context, manager, id)
            manager.notifyAppWidgetViewDataChanged(ids, R.id.widget_list)
        }

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val colors = WidgetColors(context)
            val views = RemoteViews(context.packageName, R.layout.widget_root)

            views.setInt(R.id.widget_root, "setBackgroundResource", colors.background)
            colors.setText(views, R.id.widget_title)
            colors.setSub(views, R.id.widget_status)
            colors.setSub(views, R.id.widget_empty)
            colors.setSub(views, R.id.widget_undo, "setColorFilter")
            colors.setAccent(views, R.id.widget_add)

            val items = Prefs.loadItemList(context)
            val left = items.count { !it.optBoolean("done") }
            // Ignore undo entries for deleted or already unticked items.
            val ticked = Prefs.loadUndoIds(context).firstNotNullOfOrNull { id ->
                items.find { it.optString("id") == id && it.optBoolean("done") }
            }?.optString("name")?.take(200)?.trimEnd { it.isHighSurrogate() }
            views.setTextViewText(
                R.id.widget_status,
                when {
                    ticked == null -> context.getString(R.string.widget_left, left)
                    left == 0 -> context.getString(R.string.widget_ticked, ticked)
                    else -> context.getString(R.string.widget_left_ticked, left, ticked)
                }
            )
            views.setViewVisibility(
                R.id.widget_status,
                if (left == 0 && ticked == null) View.GONE else View.VISIBLE
            )
            views.setTextViewText(
                R.id.widget_empty,
                context.getString(
                    if (items.isEmpty()) R.string.widget_empty else R.string.widget_all_done
                )
            )
            views.setViewVisibility(
                R.id.widget_undo, if (ticked == null) View.GONE else View.VISIBLE
            )
            if (ticked != null) {
                views.setContentDescription(
                    R.id.widget_undo, context.getString(R.string.widget_undo_item, ticked)
                )
            }
            val undoIntent = Intent(context, ListWidgetProvider::class.java).apply {
                action = ACTION_UNDO
            }
            views.setOnClickPendingIntent(
                R.id.widget_undo,
                PendingIntent.getBroadcast(
                    context, 3, undoIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            val adapterIntent = Intent(context, ListWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
                // RemoteViews caches adapters by intent, so each widget needs its own URI.
                data = Uri.parse("shoppinglist://widget/$widgetId")
            }
            views.setRemoteAdapter(R.id.widget_list, adapterIntent)
            views.setEmptyView(R.id.widget_list, R.id.widget_empty)

            val itemIntent = Intent(context, ListWidgetProvider::class.java).apply {
                action = ACTION_ITEM
            }
            views.setPendingIntentTemplate(
                R.id.widget_list,
                PendingIntent.getBroadcast(
                    context, 0, itemIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
                )
            )

            // Use a separate activity so quick-add does not open the Flutter screen.
            val addIntent = Intent(context, QuickAddActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            views.setOnClickPendingIntent(
                R.id.widget_add,
                PendingIntent.getActivity(
                    context, 1, addIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            views.setOnClickPendingIntent(
                R.id.widget_header,
                PendingIntent.getActivity(
                    context, 2, openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            manager.updateAppWidget(widgetId, views)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) render(context, appWidgetManager, id)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_ITEM -> handleItem(context, intent)
            ACTION_UNDO -> handleUndo(context)
        }
    }

    private fun handleItem(context: Context, intent: Intent) {
        val itemId = intent.getStringExtra(EXTRA_ITEM_ID) ?: return
        val op = intent.getStringExtra(EXTRA_OP) ?: return

        val list = Prefs.loadItemList(context)
        val index = list.indexOfFirst { it.optString("id") == itemId }
        if (index < 0) return

        when (op) {
            // Ticked items leave the widget and enter the undo history.
            OP_TOGGLE -> {
                if (list[index].optBoolean("done")) return
                Prefs.tick(list, index)
                Prefs.pushUndoId(context, itemId)
            }
            else -> return
        }
        Prefs.saveItems(context, list)
        refreshAll(context)
    }

    /** Skips stale undo ids and restores the most recent valid tick. */
    private fun handleUndo(context: Context) {
        val list = Prefs.loadItemList(context)
        val undo = Prefs.loadUndoIds(context)
        while (undo.isNotEmpty()) {
            val id = undo.removeAt(0)
            val index = list.indexOfFirst {
                it.optString("id") == id && it.optBoolean("done")
            }
            if (index < 0) continue
            Prefs.untick(list, index)
            Prefs.saveItems(context, list)
            break
        }
        Prefs.saveUndoIds(context, undo)
        refreshAll(context)
    }
}
