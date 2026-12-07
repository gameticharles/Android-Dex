package com.androiddex.companion

import android.Manifest
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.OpenableColumns
import android.provider.Settings
import android.text.format.Formatter
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.androiddex.companion.server.CompanionServerService
import com.google.android.material.appbar.MaterialToolbar
import com.google.android.material.bottomnavigation.BottomNavigationView
import com.google.android.material.button.MaterialButton
import com.google.android.material.card.MaterialCardView
import com.google.android.material.chip.Chip
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.slider.Slider
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

class MainActivity : AppCompatActivity() {

    private var currentScreen = "home" // "home", "trackpad", "presentation", "upload", "permissions"
    private lateinit var rootLayout: LinearLayout
    private lateinit var toolbar: MaterialToolbar
    private lateinit var contentContainer: FrameLayout
    private lateinit var bottomNav: BottomNavigationView
    private lateinit var prefs: SharedPreferences

    // Trackpad sensitivity
    private var trackpadSensitivity = 1.4f
    private var lastTouchX = 0f
    private var lastTouchY = 0f

    // Presentation timer
    private var timerSeconds = 0
    private var isTimerRunning = false
    private val timerHandler = Handler(Looper.getMainLooper())
    private var timerRunnable: Runnable? = null

    // File picker launcher
    private val pickFileLauncher = registerForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        uri?.let { uploadFileToDesktop(it) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        prefs = getSharedPreferences("dex_companion_prefs", Context.MODE_PRIVATE)

        // Root vertical layout
        rootLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurface))
        }

        // Material 3 Top Toolbar
        toolbar = MaterialToolbar(this).apply {
            title = "Android DEX Companion"
            setTitleTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            elevation = 0f
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurface))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dpToPx(56)
            )
        }
        rootLayout.addView(toolbar)

        // Content Container
        contentContainer = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1.0f
            )
        }
        rootLayout.addView(contentContainer)

        // Material 3 Bottom Navigation Bar
        bottomNav = BottomNavigationView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
            inflateMenu(R.menu.bottom_nav_menu)
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainer))
            itemIconTintList = createNavIconTintList()
            itemTextColor = createNavIconTintList()

            setOnItemSelectedListener { item ->
                when (item.itemId) {
                    R.id.nav_home -> {
                        showHomeScreen()
                        true
                    }
                    R.id.nav_trackpad -> {
                        showTrackpadScreen()
                        true
                    }
                    R.id.nav_presentation -> {
                        showPresentationRemoteScreen()
                        true
                    }
                    R.id.nav_upload -> {
                        showFileUploadScreen()
                        true
                    }
                    R.id.nav_permissions -> {
                        showPermissionsScreen()
                        true
                    }
                    else -> false
                }
            }
        }
        rootLayout.addView(bottomNav)

        setContentView(rootLayout)
        startCompanionService()
        showHomeScreen()
    }

    private fun startCompanionService() {
        val intent = Intent(this, CompanionServerService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun performHapticFeedback() {
        try {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(VibrationEffect.createOneShot(12, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(12)
            }
        } catch (e: Exception) {}
    }

    private fun resolveThemeColor(attrRes: Int): Int {
        val typedValue = android.util.TypedValue()
        theme.resolveAttribute(attrRes, typedValue, true)
        return typedValue.data
    }

    private fun dpToPx(dp: Int): Int {
        val scale = resources.displayMetrics.density
        return (dp * scale + 0.5f).toInt()
    }

    private fun createNavIconTintList(): ColorStateList {
        val primary = resolveThemeColor(com.google.android.material.R.attr.colorPrimary)
        val onSurfaceVariant = resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant)

        return ColorStateList(
            arrayOf(
                intArrayOf(android.R.attr.state_checked),
                intArrayOf(-android.R.attr.state_checked)
            ),
            intArrayOf(primary, onSurfaceVariant)
        )
    }

    private fun getDeviceIpAddress(): String {
        return try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            @Suppress("DEPRECATION")
            val ipAddress = wifiManager.connectionInfo.ipAddress
            @Suppress("DEPRECATION")
            Formatter.formatIpAddress(ipAddress) ?: "127.0.0.1"
        } catch (e: Exception) {
            "127.0.0.1"
        }
    }

    // =========================================================================
    // 1. DASHBOARD / HOME SCREEN (Material 3)
    // =========================================================================
    private fun showHomeScreen() {
        currentScreen = "home"
        contentContainer.removeAllViews()

        val scrollView = ScrollView(this).apply {
            isFillViewport = true
        }

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(20), dpToPx(16), dpToPx(20), dpToPx(24))
        }

        // 1. Hero Server Status Card
        val statusCard = MaterialCardView(this).apply {
            radius = dpToPx(24).toFloat()
            cardElevation = dpToPx(2).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainerHigh))
            strokeWidth = 0
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dpToPx(16)
            }
        }

        val cardContent = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(20), dpToPx(20), dpToPx(20), dpToPx(20))
        }

        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val iconBadge = ImageView(this).apply {
            setImageResource(R.drawable.ic_control_center)
            setColorFilter(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
            layoutParams = LinearLayout.LayoutParams(dpToPx(28), dpToPx(28)).apply {
                rightMargin = dpToPx(12)
            }
        }

        val titleCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val tvCardTitle = TextView(this).apply {
            text = "DEX Companion Server"
            textSize = 16f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }

        val tvCardSub = TextView(this).apply {
            text = "High-Performance Telemetry Bridge"
            textSize = 12f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
        }

        titleCol.addView(tvCardTitle)
        titleCol.addView(tvCardSub)

        val statusChip = Chip(this).apply {
            text = "LIVE"
            chipBackgroundColor = ColorStateList.valueOf(0xFF10B981.toInt())
            setTextColor(Color.WHITE)
            textSize = 11f
            setTypeface(null, Typeface.BOLD)
            isClickable = false
        }

        topRow.addView(iconBadge)
        topRow.addView(titleCol)
        topRow.addView(statusChip)
        cardContent.addView(topRow)

        // IP Address & Ports details
        val ipLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(14), dpToPx(12), dpToPx(14), dpToPx(12))
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainer))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dpToPx(16)
                bottomMargin = dpToPx(12)
            }
        }

        val ipText = TextView(this).apply {
            text = "HTTP API: http://${getDeviceIpAddress()}:8080"
            textSize = 13f
            setTypeface(Typeface.MONOSPACE, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
        }

        val wsText = TextView(this).apply {
            text = "WebSocket Stream: Port 38947 • Auth Ready"
            textSize = 11f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
        }

        ipLayout.addView(ipText)
        ipLayout.addView(wsText)
        cardContent.addView(ipLayout)

        // Service toggle switch row
        val switchRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val tvToggle = TextView(this).apply {
            text = "Companion Background Service"
            textSize = 13f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val serviceSwitch = MaterialSwitch(this).apply {
            isChecked = true
            setOnCheckedChangeListener { _, isChecked ->
                performHapticFeedback()
                if (isChecked) {
                    startCompanionService()
                } else {
                    stopService(Intent(this@MainActivity, CompanionServerService::class.java))
                }
            }
        }

        switchRow.addView(tvToggle)
        switchRow.addView(serviceSwitch)
        cardContent.addView(switchRow)

        statusCard.addView(cardContent)
        layout.addView(statusCard)

        // 2. Quick Actions Grid
        val tvSection = TextView(this).apply {
            text = "QUICK ACTIONS"
            textSize = 11f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOutline))
            letterSpacing = 0.1f
            setPadding(dpToPx(4), dpToPx(8), dpToPx(4), dpToPx(8))
        }
        layout.addView(tvSection)

        layout.addView(createActionCard("Send File to DEX", "Fast wireless file transfer to desktop", R.drawable.ic_folder_upload) {
            bottomNav.selectedItemId = R.id.nav_upload
        })

        layout.addView(createActionCard("Virtual Trackpad", "Multi-touch mouse & gestures controller", R.drawable.ic_touchpad) {
            bottomNav.selectedItemId = R.id.nav_trackpad
        })

        layout.addView(createActionCard("Presentation Remote", "Control PowerPoint & Google Slides wirelessly", R.drawable.ic_slideshow) {
            bottomNav.selectedItemId = R.id.nav_presentation
        })

        layout.addView(createActionCard("Permissions & Privacy", "Grant SMS, contacts, and notification bridges", R.drawable.ic_settings) {
            bottomNav.selectedItemId = R.id.nav_permissions
        })

        scrollView.addView(layout)
        contentContainer.addView(scrollView)
    }

    private fun createActionCard(title: String, subtitle: String, iconRes: Int, onClick: () -> Unit): MaterialCardView {
        val card = MaterialCardView(this).apply {
            radius = dpToPx(16).toFloat()
            cardElevation = dpToPx(1).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainer))
            strokeWidth = 0
            isClickable = true
            isFocusable = true
            setOnClickListener {
                performHapticFeedback()
                onClick()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dpToPx(10)
            }
        }

        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16))
        }

        val icon = ImageView(this).apply {
            setImageResource(iconRes)
            setColorFilter(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
            layoutParams = LinearLayout.LayoutParams(dpToPx(24), dpToPx(24)).apply {
                rightMargin = dpToPx(14)
            }
        }

        val textCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val tvTitle = TextView(this).apply {
            text = title
            textSize = 14f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }

        val tvSub = TextView(this).apply {
            text = subtitle
            textSize = 12f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
        }

        textCol.addView(tvTitle)
        textCol.addView(tvSub)

        row.addView(icon)
        row.addView(textCol)
        card.addView(row)
        return card
    }

    // =========================================================================
    // 2. TRACKPAD SCREEN (Material 3)
    // =========================================================================
    private fun showTrackpadScreen() {
        currentScreen = "trackpad"
        contentContainer.removeAllViews()

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(16))
        }

        // Header info
        val tvHeader = TextView(this).apply {
            text = "Wireless Touchpad"
            textSize = 18f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }
        val tvSub = TextView(this).apply {
            text = "1 Finger: Move & Click • 2 Fingers: Right Click & Scroll"
            textSize = 12f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
        }
        layout.addView(tvHeader)
        layout.addView(tvSub)

        // Main Touch Surface Card
        val trackpadCard = MaterialCardView(this).apply {
            radius = dpToPx(24).toFloat()
            cardElevation = dpToPx(2).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainerHighest))
            strokeWidth = dpToPx(2)
            strokeColor = resolveThemeColor(com.google.android.material.R.attr.colorOutline)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1.0f
            ).apply {
                topMargin = dpToPx(12)
                bottomMargin = dpToPx(12)
            }
        }

        val trackpadSurface = View(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )

            setOnTouchListener { _, event ->
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> {
                        lastTouchX = event.x
                        lastTouchY = event.y
                        true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dx = (event.x - lastTouchX) * trackpadSensitivity
                        val dy = (event.y - lastTouchY) * trackpadSensitivity
                        lastTouchX = event.x
                        lastTouchY = event.y

                        if (event.pointerCount == 1) {
                            sendTrackpadEvent("move", dx, dy)
                        } else if (event.pointerCount >= 2) {
                            sendTrackpadEvent("scroll", 0f, dy * 0.5f)
                        }
                        true
                    }
                    MotionEvent.ACTION_UP -> {
                        val duration = event.eventTime - event.downTime
                        if (duration < 200) {
                            performHapticFeedback()
                            sendTrackpadEvent("click", 1f, 0f) // Left click
                        }
                        true
                    }
                    MotionEvent.ACTION_POINTER_UP -> {
                        if (event.pointerCount == 2) {
                            performHapticFeedback()
                            sendTrackpadEvent("click", 3f, 0f) // Right click
                        }
                        true
                    }
                    else -> false
                }
            }
        }

        trackpadCard.addView(trackpadSurface)
        layout.addView(trackpadCard)

        // Bottom Left/Right Click Buttons
        val buttonRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }

        val btnLeft = MaterialButton(this).apply {
            text = "Left Click"
            cornerRadius = dpToPx(16)
            layoutParams = LinearLayout.LayoutParams(0, dpToPx(52), 1.0f).apply {
                rightMargin = dpToPx(8)
            }
            setOnClickListener {
                performHapticFeedback()
                sendTrackpadEvent("click", 1f, 0f)
            }
        }

        val btnRight = MaterialButton(this).apply {
            text = "Right Click"
            cornerRadius = dpToPx(16)
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSecondaryContainer))
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSecondaryContainer))
            layoutParams = LinearLayout.LayoutParams(0, dpToPx(52), 1.0f).apply {
                leftMargin = dpToPx(8)
            }
            setOnClickListener {
                performHapticFeedback()
                sendTrackpadEvent("click", 3f, 0f)
            }
        }

        buttonRow.addView(btnLeft)
        buttonRow.addView(btnRight)
        layout.addView(buttonRow)

        contentContainer.addView(layout)
    }

    private fun sendTrackpadEvent(type: String, dx: Float, dy: Float) {
        thread {
            try {
                val url = URL("http://127.0.0.1:8080/input/mouse")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.connectTimeout = 300
                conn.readTimeout = 300
                conn.doOutput = true
                conn.setRequestProperty("Content-Type", "application/json")

                val payload = JSONObject().apply {
                    put("type", type)
                    put("dx", dx.toDouble())
                    put("dy", dy.toDouble())
                }

                conn.outputStream.use { it.write(payload.toString().toByteArray()) }
                conn.responseCode
                conn.disconnect()
            } catch (e: Exception) {}
        }
    }

    // =========================================================================
    // 3. PRESENTATION REMOTE SCREEN (Material 3)
    // =========================================================================
    private fun showPresentationRemoteScreen() {
        currentScreen = "presentation"
        contentContainer.removeAllViews()

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(20), dpToPx(16), dpToPx(20), dpToPx(20))
        }

        // Header & Timer Card
        val timerCard = MaterialCardView(this).apply {
            radius = dpToPx(20).toFloat()
            cardElevation = dpToPx(2).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainerHigh))
            strokeWidth = 0
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dpToPx(16)
            }
        }

        val timerContent = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dpToPx(16), dpToPx(14), dpToPx(16), dpToPx(14))
        }

        val tvTimer = TextView(this).apply {
            text = String.format("%02d:%02d", timerSeconds / 60, timerSeconds % 60)
            textSize = 24f
            setTypeface(Typeface.MONOSPACE, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val btnToggleTimer = MaterialButton(this).apply {
            text = if (isTimerRunning) "Pause" else "Start"
            cornerRadius = dpToPx(12)
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSecondaryContainer))
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSecondaryContainer))
            setOnClickListener {
                performHapticFeedback()
                if (isTimerRunning) {
                    isTimerRunning = false
                    timerRunnable?.let { timerHandler.removeCallbacks(it) }
                    text = "Start"
                } else {
                    isTimerRunning = true
                    text = "Pause"
                    startPresentationTimer(tvTimer)
                }
            }
        }

        val btnResetTimer = MaterialButton(this).apply {
            text = "Reset"
            cornerRadius = dpToPx(12)
            strokeWidth = dpToPx(1)
            strokeColor = ColorStateList.valueOf(resolveThemeColor(com.google.android.material.R.attr.colorOutline))
            setBackgroundColor(Color.TRANSPARENT)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                leftMargin = dpToPx(8)
            }
            setOnClickListener {
                performHapticFeedback()
                timerSeconds = 0
                tvTimer.text = "00:00"
            }
        }

        timerContent.addView(tvTimer)
        timerContent.addView(btnToggleTimer)
        timerContent.addView(btnResetTimer)
        timerCard.addView(timerContent)
        layout.addView(timerCard)

        // Giant Next Slide Button
        val btnNext = MaterialButton(this).apply {
            text = "NEXT SLIDE ▶"
            textSize = 18f
            setTypeface(null, Typeface.BOLD)
            cornerRadius = dpToPx(24)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1.2f
            ).apply {
                bottomMargin = dpToPx(12)
            }
            setOnClickListener {
                performHapticFeedback()
                sendPresentationKey("next")
            }
        }
        layout.addView(btnNext)

        // Previous Slide Button
        val btnPrev = MaterialButton(this).apply {
            text = "◀ PREVIOUS SLIDE"
            textSize = 16f
            setTypeface(null, Typeface.BOLD)
            cornerRadius = dpToPx(24)
            setBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSecondaryContainer))
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSecondaryContainer))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                0.8f
            ).apply {
                bottomMargin = dpToPx(12)
            }
            setOnClickListener {
                performHapticFeedback()
                sendPresentationKey("prev")
            }
        }
        layout.addView(btnPrev)

        // Quick Presentation Tools (Fullscreen, Blackout)
        val toolRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }

        val btnFullscreen = MaterialButton(this).apply {
            text = "Fullscreen (F5)"
            cornerRadius = dpToPx(14)
            strokeWidth = dpToPx(1)
            strokeColor = ColorStateList.valueOf(resolveThemeColor(com.google.android.material.R.attr.colorOutline))
            setBackgroundColor(Color.TRANSPARENT)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            layoutParams = LinearLayout.LayoutParams(0, dpToPx(48), 1.0f).apply {
                rightMargin = dpToPx(6)
            }
            setOnClickListener {
                performHapticFeedback()
                sendPresentationKey("fullscreen")
            }
        }

        val btnBlackout = MaterialButton(this).apply {
            text = "Blackout (B)"
            cornerRadius = dpToPx(14)
            strokeWidth = dpToPx(1)
            strokeColor = ColorStateList.valueOf(resolveThemeColor(com.google.android.material.R.attr.colorOutline))
            setBackgroundColor(Color.TRANSPARENT)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            layoutParams = LinearLayout.LayoutParams(0, dpToPx(48), 1.0f).apply {
                leftMargin = dpToPx(6)
            }
            setOnClickListener {
                performHapticFeedback()
                sendPresentationKey("blackout")
            }
        }

        toolRow.addView(btnFullscreen)
        toolRow.addView(btnBlackout)
        layout.addView(toolRow)

        contentContainer.addView(layout)
    }

    private fun startPresentationTimer(tvTimer: TextView) {
        timerRunnable = object : Runnable {
            override fun run() {
                if (isTimerRunning) {
                    timerSeconds++
                    tvTimer.text = String.format("%02d:%02d", timerSeconds / 60, timerSeconds % 60)
                    timerHandler.postDelayed(this, 1000)
                }
            }
        }
        timerHandler.postDelayed(timerRunnable!!, 1000)
    }

    private fun sendPresentationKey(action: String) {
        thread {
            try {
                val url = URL("http://127.0.0.1:8080/input/presentation")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.connectTimeout = 400
                conn.readTimeout = 400
                conn.doOutput = true
                conn.setRequestProperty("Content-Type", "application/json")

                val payload = JSONObject().apply {
                    put("action", action)
                }

                conn.outputStream.use { it.write(payload.toString().toByteArray()) }
                conn.responseCode
                conn.disconnect()
            } catch (e: Exception) {}
        }
    }

    // =========================================================================
    // 4. FILE UPLOAD SCREEN (Material 3)
    // =========================================================================
    private fun showFileUploadScreen() {
        currentScreen = "upload"
        contentContainer.removeAllViews()

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dpToPx(24), dpToPx(24), dpToPx(24), dpToPx(24))
        }

        val card = MaterialCardView(this).apply {
            radius = dpToPx(24).toFloat()
            cardElevation = dpToPx(2).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainerHigh))
            strokeWidth = 0
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }

        val cardContent = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dpToPx(24), dpToPx(32), dpToPx(24), dpToPx(32))
        }

        val icon = ImageView(this).apply {
            setImageResource(R.drawable.ic_folder_upload)
            setColorFilter(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
            layoutParams = LinearLayout.LayoutParams(dpToPx(48), dpToPx(48)).apply {
                bottomMargin = dpToPx(16)
            }
        }

        val title = TextView(this).apply {
            text = "Wireless DEX File Drop"
            textSize = 18f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }

        val sub = TextView(this).apply {
            text = "Select any document, photo, or APK to send directly to your Linux DEX desktop Downloads folder."
            textSize = 13f
            gravity = Gravity.CENTER
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dpToPx(8)
                bottomMargin = dpToPx(24)
            }
        }

        val btnSelect = MaterialButton(this).apply {
            text = "Select File to Send"
            cornerRadius = dpToPx(16)
            layoutParams = LinearLayout.LayoutParams(
                dpToPx(220),
                dpToPx(52)
            )
            setOnClickListener {
                performHapticFeedback()
                pickFileLauncher.launch("*/*")
            }
        }

        cardContent.addView(icon)
        cardContent.addView(title)
        cardContent.addView(sub)
        cardContent.addView(btnSelect)
        card.addView(cardContent)
        layout.addView(card)

        contentContainer.addView(layout)
    }

    private fun uploadFileToDesktop(uri: Uri) {
        val fileName = getFileName(uri) ?: "dex_file_${System.currentTimeMillis()}"
        Toast.makeText(this, "Uploading $fileName...", Toast.LENGTH_SHORT).show()

        thread {
            try {
                val input: InputStream? = contentResolver.openInputStream(uri)
                val buffer = ByteArrayOutputStream()
                input?.use { it.copyTo(buffer) }
                val fileBytes = buffer.toByteArray()

                val url = URL("http://127.0.0.1:8080/files/upload?filename=${Uri.encode(fileName)}")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.doOutput = true
                conn.connectTimeout = 5000
                conn.readTimeout = 10000
                conn.setRequestProperty("Content-Type", "application/octet-stream")

                conn.outputStream.use { it.write(fileBytes) }
                val resCode = conn.responseCode
                conn.disconnect()

                runOnUiThread {
                    if (resCode == 200) {
                        Toast.makeText(this@MainActivity, "Uploaded $fileName to DEX desktop ✓", Toast.LENGTH_LONG).show()
                    } else {
                        Toast.makeText(this@MainActivity, "Upload failed with status $resCode", Toast.LENGTH_SHORT).show()
                    }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    Toast.makeText(this@MainActivity, "Upload error: ${e.message}", Toast.LENGTH_SHORT).show()
                }
            }
        }
    }

    private fun getFileName(uri: Uri): String? {
        var name: String? = null
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx != -1) name = cursor.getString(idx)
            }
        }
        return name
    }

    // =========================================================================
    // 5. PERMISSIONS & PRIVACY SCREEN (Material 3)
    // =========================================================================
    private fun showPermissionsScreen() {
        currentScreen = "permissions"
        contentContainer.removeAllViews()

        val scrollView = ScrollView(this).apply { isFillViewport = true }
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(20), dpToPx(16), dpToPx(20), dpToPx(24))
        }

        val tvHeader = TextView(this).apply {
            text = "Permissions & Bridges"
            textSize = 18f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }

        val tvSub = TextView(this).apply {
            text = "Manage hardware and system integrations exposed to DEX"
            textSize = 12f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dpToPx(16)
            }
        }
        layout.addView(tvHeader)
        layout.addView(tvSub)

        // Permission Items
        layout.addView(createPermissionItem("Contacts Sync", Manifest.permission.READ_CONTACTS))
        layout.addView(createPermissionItem("SMS Messaging", Manifest.permission.READ_SMS))
        layout.addView(createPermissionItem("Call Logs & Telephony", Manifest.permission.READ_CALL_LOG))
        layout.addView(createPermissionItem("Notification Bridge", "android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"))
        layout.addView(createPermissionItem("Battery Saver Whitelist", "power_whitelist"))

        // Grant All Button
        val btnGrantAll = MaterialButton(this).apply {
            text = "Grant All Permissions"
            cornerRadius = dpToPx(16)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dpToPx(52)
            ).apply {
                topMargin = dpToPx(16)
            }
            setOnClickListener {
                performHapticFeedback()
                requestAllPermissions()
            }
        }
        layout.addView(btnGrantAll)

        scrollView.addView(layout)
        contentContainer.addView(scrollView)
    }

    private fun createPermissionItem(name: String, permission: String): MaterialCardView {
        val card = MaterialCardView(this).apply {
            radius = dpToPx(16).toFloat()
            cardElevation = dpToPx(1).toFloat()
            setCardBackgroundColor(resolveThemeColor(com.google.android.material.R.attr.colorSurfaceContainer))
            strokeWidth = 0
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dpToPx(8)
            }
        }

        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dpToPx(16), dpToPx(14), dpToPx(16), dpToPx(14))
        }

        val isGranted = if (permission == "power_whitelist") {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            pm.isIgnoringBatteryOptimizations(packageName)
        } else if (permission.contains("NOTIFICATION")) {
            val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            flat?.contains(packageName) == true
        } else {
            ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
        }

        val tvName = TextView(this).apply {
            text = name
            textSize = 14f
            setTypeface(null, Typeface.BOLD)
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val statusChip = Chip(this).apply {
            text = if (isGranted) "GRANTED" else "DENIED"
            chipBackgroundColor = ColorStateList.valueOf(
                if (isGranted) 0xFF10B981.toInt() else 0xFFF43F5E.toInt()
            )
            setTextColor(Color.WHITE)
            textSize = 10f
            setTypeface(null, Typeface.BOLD)
            isClickable = false
        }

        row.addView(tvName)
        row.addView(statusChip)
        card.addView(row)
        return card
    }

    private fun requestAllPermissions() {
        val permissions = mutableListOf(
            Manifest.permission.READ_CONTACTS,
            Manifest.permission.WRITE_CONTACTS,
            Manifest.permission.READ_CALL_LOG,
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.CALL_PHONE,
            Manifest.permission.READ_SMS,
            Manifest.permission.SEND_SMS,
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
            permissions.add(Manifest.permission.READ_MEDIA_IMAGES)
            permissions.add(Manifest.permission.READ_MEDIA_AUDIO)
        }

        ActivityCompat.requestPermissions(this, permissions.toTypedArray(), 1001)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (currentScreen == "permissions") {
            showPermissionsScreen()
        }
    }
}
