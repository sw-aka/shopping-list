package com.alldeploy.shoppinglist

import android.app.Activity
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.ImageButton
import android.widget.LinearLayout
import org.json.JSONObject

private const val SHARE_TITLE = "Shopping list"

private const val SPACE = "\t-\r \u00a0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000\ufeff"
private val EDGES = Regex("^[$SPACE\u0085]+|[$SPACE\u0085]+$")
private val BULLET =
    Regex("^(?:[☐☑☒✓✔•●▪◦*\u2013\\-]|\\[[ xX]?\\]|[0-9]{1,3}[.)])[$SPACE]+")

internal fun parseNames(text: String): List<String> {
    val lines = text.split(Regex("[\r\n]+"))
        .map { it.replace(EDGES, "") }
        .filter { it.isNotEmpty() }
    val names = if (lines.size > 1 && lines[0] == SHARE_TITLE) lines.drop(1) else lines
    return names
        .map { it.replaceFirst(BULLET, "").replace(EDGES, "") }
        .filter { it.isNotEmpty() }
}

/** Native add field over the home screen. Writes to the shared store. */
class QuickAddActivity : Activity() {

    private lateinit var input: EditText

    /** Disambiguates ids created within the same millisecond. */
    private var counter = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.setGravity(Gravity.BOTTOM)
        window.setLayout(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT
        )
        setFinishOnTouchOutside(true)

        setContentView(R.layout.quick_add)

        val colors = WidgetColors(this)
        findViewById<LinearLayout>(R.id.quick_add_bar)
            .setBackgroundResource(colors.background)
        findViewById<ImageButton>(R.id.quick_add_submit).apply {
            setColorFilter(colors.accent)
            setOnClickListener { submit() }
        }
        input = findViewById(R.id.quick_add_input)
        input.setTextColor(colors.text)
        input.setHintTextColor(colors.sub)
        input.accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(
                host: View,
                info: AccessibilityNodeInfo
            ) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                val label = getString(R.string.widget_add)
                if (input.text.isEmpty()) info.text = label
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) info.hintText = label
            }
        }
        input.setOnFocusChangeListener { _, _ -> input.setHint(R.string.widget_add) }
        input.setOnEditorActionListener { _, actionId, event ->
            when {
                actionId == EditorInfo.IME_ACTION_DONE -> {
                    submit()
                    true
                }
                // Some hardware keyboards send Enter instead of an IME action.
                // Consume both phases to avoid submitting twice.
                actionId == EditorInfo.IME_NULL &&
                    event?.keyCode == KeyEvent.KEYCODE_ENTER -> {
                    if (event.action == KeyEvent.ACTION_DOWN) submit()
                    true
                }
                else -> false
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // Some launchers ignore stateAlwaysVisible for dialog windows.
        input.requestFocus()
        input.post {
            (getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager)
                .showSoftInput(input, InputMethodManager.SHOW_IMPLICIT)
        }
    }

    override fun onPause() {
        if (!isChangingConfigurations) submit()
        super.onPause()
    }

    private fun submit() {
        val names = parseNames(input.text.toString())
        if (names.isEmpty()) return
        val items = Prefs.loadItemList(this)
        for (name in names) {
            Prefs.insertActive(
                items,
                JSONObject()
                    .put("id", newId())
                    .put("name", name)
                    .put("done", false)
            )
        }
        Prefs.saveItems(this, items)
        ListWidgetProvider.refreshAll(this)
        input.setText("")
        val added =
            if (names.size == 1) getString(R.string.widget_added, names[0])
            else getString(R.string.widget_added_many, names.size)
        input.hint = added
        input.announceForAccessibility(added)
    }

    // The w marker after the timestamp separates widget ids from Flutter ids.
    private fun newId() = "${System.currentTimeMillis() * 1000}-w${counter++}"
}
