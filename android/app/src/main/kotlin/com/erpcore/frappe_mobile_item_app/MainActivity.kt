package com.erpcore.frappe_mobile_item_app

import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.view.View
import android.webkit.CookieManager
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val bluetoothChannelName =
      "com.erpcore.frappe_mobile_item_app/bluetooth_discovery"
  private val printCaptureChannelName =
      "com.erpcore.frappe_mobile_item_app/print_capture"
  private val discoveryTimeoutMillis = 12_000L
  private val previewCaptureTimeoutMillis = 20_000L
  private val mainHandler = Handler(Looper.getMainLooper())
  private val discoveredDevices = linkedMapOf<String, Map<String, Any?>>()

  private var discoveryReceiver: BroadcastReceiver? = null
  private var pendingDiscoveryResult: MethodChannel.Result? = null
  private var bondReceiver: BroadcastReceiver? = null
  private var pendingBondResult: MethodChannel.Result? = null
  private var pendingBondAddress: String? = null
  private var pendingCaptureResult: MethodChannel.Result? = null
  private var captureWebView: WebView? = null

  private val discoveryTimeoutRunnable = Runnable {
    finishDiscovery()
  }
  private val bondTimeoutRunnable = Runnable {
    finishBonding(success = false)
  }
  private val previewCaptureTimeoutRunnable = Runnable {
    finishPreviewCapture(
        errorCode = "capture_timeout",
        errorMessage = "Timed out while capturing the print preview.",
    )
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        bluetoothChannelName,
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "discoverDevices" -> discoverDevices(result)
        "pairDevice" -> pairDevice(call, result)
        else -> result.notImplemented()
      }
    }

    MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        printCaptureChannelName,
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "capturePrintPreview" -> capturePrintPreview(call, result)
        else -> result.notImplemented()
      }
    }
  }

  override fun onDestroy() {
    cancelDiscoveryState()
    cancelBondingState()
    cancelPreviewCapture()
    super.onDestroy()
  }

  @SuppressLint("MissingPermission")
  private fun discoverDevices(result: MethodChannel.Result) {
    val adapter = BluetoothAdapter.getDefaultAdapter()
    if (adapter == null) {
      result.success(emptyList<Map<String, Any?>>())
      return
    }
    if (pendingDiscoveryResult != null) {
      result.error(
          "discovery_in_progress",
          "Bluetooth discovery is already running.",
          null,
      )
      return
    }

    discoveredDevices.clear()
    pendingDiscoveryResult = result

    val receiver =
        object : BroadcastReceiver() {
          override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
              BluetoothDevice.ACTION_FOUND -> {
                val device: BluetoothDevice? =
                    intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
                if (device != null) {
                  addDevice(device)
                }
              }
              BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> finishDiscovery()
            }
          }
        }

    val filter =
        IntentFilter().apply {
          addAction(BluetoothDevice.ACTION_FOUND)
          addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED)
        }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
    } else {
      registerReceiver(receiver, filter)
    }
    discoveryReceiver = receiver

    adapter.bondedDevices?.forEach { device ->
      addDevice(device)
    }

    if (adapter.isDiscovering) {
      adapter.cancelDiscovery()
    }

    val started = adapter.startDiscovery()
    if (!started) {
      finishDiscovery(
          errorCode = "discovery_failed",
          errorMessage = "Unable to start Bluetooth discovery.",
      )
      return
    }

    mainHandler.postDelayed(discoveryTimeoutRunnable, discoveryTimeoutMillis)
  }

  @SuppressLint("MissingPermission")
  private fun pairDevice(call: MethodCall, result: MethodChannel.Result) {
    val address = (call.argument<String>("address") ?: "").trim()
    if (address.isEmpty()) {
      result.success(false)
      return
    }

    val adapter = BluetoothAdapter.getDefaultAdapter()
    if (adapter == null) {
      result.success(false)
      return
    }

    val device =
        try {
          adapter.getRemoteDevice(address)
        } catch (_: IllegalArgumentException) {
          null
        }
    if (device == null) {
      result.success(false)
      return
    }

    if (device.bondState == BluetoothDevice.BOND_BONDED) {
      result.success(true)
      return
    }

    if (pendingBondResult != null) {
      result.error(
          "bond_in_progress",
          "Bluetooth pairing is already running.",
          null,
      )
      return
    }

    pendingBondResult = result
    pendingBondAddress = address

    val receiver =
        object : BroadcastReceiver() {
          override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != BluetoothDevice.ACTION_BOND_STATE_CHANGED) {
              return
            }
            val bondedDevice: BluetoothDevice? =
                intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
            val bondedAddress = bondedDevice?.address?.trim().orEmpty()
            if (bondedAddress != pendingBondAddress) {
              return
            }
            when (bondedDevice?.bondState) {
              BluetoothDevice.BOND_BONDED -> finishBonding(success = true)
              BluetoothDevice.BOND_NONE -> finishBonding(success = false)
            }
          }
        }

    val filter = IntentFilter(BluetoothDevice.ACTION_BOND_STATE_CHANGED)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
    } else {
      registerReceiver(receiver, filter)
    }
    bondReceiver = receiver

    val started =
        try {
          device.createBond()
        } catch (_: Throwable) {
          false
        }
    if (!started) {
      finishBonding(success = false)
      return
    }

    mainHandler.postDelayed(bondTimeoutRunnable, discoveryTimeoutMillis)
  }

  @SuppressLint("MissingPermission")
  private fun addDevice(device: BluetoothDevice) {
    val address = device.address?.trim().orEmpty()
    if (address.isEmpty()) {
      return
    }

    val name = device.name?.trim().orEmpty()
    discoveredDevices[address] =
        mapOf(
            "name" to name,
            "address" to address,
            "isPaired" to (device.bondState == BluetoothDevice.BOND_BONDED),
        )
  }

  private fun finishDiscovery(
      errorCode: String? = null,
      errorMessage: String? = null,
  ) {
    val result = pendingDiscoveryResult ?: return
    pendingDiscoveryResult = null
    mainHandler.removeCallbacks(discoveryTimeoutRunnable)

    val adapter = BluetoothAdapter.getDefaultAdapter()
    if (adapter != null && adapter.isDiscovering) {
      try {
        @Suppress("MissingPermission")
        adapter.cancelDiscovery()
      } catch (_: Throwable) {}
    }

    discoveryReceiver?.let { receiver ->
      try {
        unregisterReceiver(receiver)
      } catch (_: IllegalArgumentException) {}
    }
    discoveryReceiver = null

    if (errorCode != null) {
      result.error(errorCode, errorMessage, null)
      return
    }

    result.success(discoveredDevices.values.toList())
  }

  private fun cancelDiscoveryState() {
    finishDiscovery(errorCode = "cancelled", errorMessage = "Discovery cancelled.")
  }

  private fun finishBonding(success: Boolean) {
    val result = pendingBondResult ?: return
    pendingBondResult = null
    pendingBondAddress = null
    mainHandler.removeCallbacks(bondTimeoutRunnable)

    bondReceiver?.let { receiver ->
      try {
        unregisterReceiver(receiver)
      } catch (_: IllegalArgumentException) {}
    }
    bondReceiver = null

    result.success(success)
  }

  private fun cancelBondingState() {
    finishBonding(success = false)
  }

  private fun capturePrintPreview(call: MethodCall, result: MethodChannel.Result) {
    val url = (call.argument<String>("url") ?: "").trim()
    if (url.isEmpty()) {
      result.error("invalid_url", "Print preview URL is required.", null)
      return
    }
    if (pendingCaptureResult != null) {
      result.error(
          "capture_in_progress",
          "Print preview capture is already running.",
          null,
      )
      return
    }

    val targetWidthPx = (call.argument<Int>("targetWidthPx") ?: 900).coerceIn(384, 1600)
    val textZoomPercent = (call.argument<Int>("textZoomPercent") ?: 100).coerceIn(90, 180)
    val renderDelayMillis = (call.argument<Int>("renderDelayMs") ?: 500).toLong().coerceIn(100L, 5_000L)
    val cookieHeader = call.argument<String>("cookieHeader") ?: ""

    destroyCaptureWebView()
    pendingCaptureResult = result

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      try {
        WebView.enableSlowWholeDocumentDraw()
      } catch (_: Throwable) {}
    }

    val webView = WebView(this)
    captureWebView = webView

    val cookieManager = CookieManager.getInstance()
    cookieManager.setAcceptCookie(true)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      cookieManager.setAcceptThirdPartyCookies(webView, true)
    }
    seedCaptureCookies(cookieManager, url, cookieHeader)

    webView.setBackgroundColor(Color.WHITE)
    webView.isVerticalScrollBarEnabled = false
    webView.isHorizontalScrollBarEnabled = false
    webView.settings.apply {
      javaScriptEnabled = true
      domStorageEnabled = true
      loadWithOverviewMode = true
      useWideViewPort = true
      textZoom = textZoomPercent
      cacheMode = WebSettings.LOAD_NO_CACHE
      builtInZoomControls = false
      displayZoomControls = false
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        safeBrowsingEnabled = true
      }
    }
    webView.webViewClient =
        object : WebViewClient() {
          override fun onPageFinished(view: WebView?, finishedUrl: String?) {
            if (captureWebView !== webView || pendingCaptureResult == null) {
              return
            }
            mainHandler.postDelayed(
                { captureLoadedPreview(webView, targetWidthPx) },
                renderDelayMillis,
            )
          }

          override fun onReceivedError(
              view: WebView?,
              request: WebResourceRequest?,
              error: WebResourceError?,
          ) {
            if (request != null && !request.isForMainFrame) {
              return
            }
            finishPreviewCapture(
                errorCode = "capture_failed",
                errorMessage = error?.description?.toString()?.trim().orEmpty()
                    .ifBlank { "Unable to load the print preview." },
            )
          }
        }

    webView.measure(
        View.MeasureSpec.makeMeasureSpec(targetWidthPx, View.MeasureSpec.EXACTLY),
        View.MeasureSpec.makeMeasureSpec(1, View.MeasureSpec.UNSPECIFIED),
    )
    webView.layout(0, 0, targetWidthPx, 1)
    if (cookieHeader.isBlank()) {
      webView.loadUrl(url)
    } else {
      webView.loadUrl(url, mapOf("Cookie" to cookieHeader))
    }

    mainHandler.postDelayed(previewCaptureTimeoutRunnable, previewCaptureTimeoutMillis)
  }

  private fun captureLoadedPreview(webView: WebView, targetWidthPx: Int) {
    if (captureWebView !== webView || pendingCaptureResult == null) {
      return
    }

    webView.post {
      if (captureWebView !== webView || pendingCaptureResult == null) {
        return@post
      }

      try {
        val scale = webView.scale.takeIf { it > 0f } ?: resources.displayMetrics.density
        val contentHeightPx =
            (webView.contentHeight * scale).toInt().coerceAtLeast(1).coerceAtMost(20_000)

        webView.measure(
            View.MeasureSpec.makeMeasureSpec(targetWidthPx, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(contentHeightPx, View.MeasureSpec.EXACTLY),
        )
        webView.layout(0, 0, targetWidthPx, contentHeightPx)

        val bitmap =
            Bitmap.createBitmap(targetWidthPx, contentHeightPx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE)
        webView.draw(canvas)

        val outputStream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
        bitmap.recycle()

        finishPreviewCapture(bytes = outputStream.toByteArray())
      } catch (error: Throwable) {
        finishPreviewCapture(
            errorCode = "capture_failed",
            errorMessage = error.message?.trim().orEmpty()
                .ifBlank { "Unable to capture the print preview." },
        )
      }
    }
  }

  private fun seedCaptureCookies(
      cookieManager: CookieManager,
      url: String,
      cookieHeader: String,
  ) {
    if (cookieHeader.isBlank()) {
      return
    }

    val uri = android.net.Uri.parse(url)
    val cookieUrl = "${uri.scheme}://${uri.authority}/"
    cookieHeader.split(";").forEach { pair ->
      val trimmed = pair.trim()
      if (!trimmed.contains("=")) {
        return@forEach
      }
      val separatorIndex = trimmed.indexOf('=')
      val key = trimmed.substring(0, separatorIndex).trim()
      val value = trimmed.substring(separatorIndex + 1).trim()
      if (key.isBlank()) {
        return@forEach
      }
      cookieManager.setCookie(cookieUrl, "$key=$value; path=/")
    }
    cookieManager.flush()
  }

  private fun finishPreviewCapture(
      bytes: ByteArray? = null,
      errorCode: String? = null,
      errorMessage: String? = null,
  ) {
    val result = pendingCaptureResult ?: run {
      destroyCaptureWebView()
      mainHandler.removeCallbacks(previewCaptureTimeoutRunnable)
      return
    }
    pendingCaptureResult = null
    mainHandler.removeCallbacks(previewCaptureTimeoutRunnable)
    destroyCaptureWebView()

    if (errorCode != null) {
      result.error(errorCode, errorMessage, null)
      return
    }

    result.success(bytes)
  }

  private fun destroyCaptureWebView() {
    captureWebView?.let { webView ->
      try {
        webView.stopLoading()
      } catch (_: Throwable) {}
      try {
        webView.loadUrl("about:blank")
      } catch (_: Throwable) {}
      try {
        webView.webViewClient = WebViewClient()
      } catch (_: Throwable) {}
      try {
        webView.removeAllViews()
      } catch (_: Throwable) {}
      try {
        webView.destroy()
      } catch (_: Throwable) {}
    }
    captureWebView = null
  }

  private fun cancelPreviewCapture() {
    finishPreviewCapture(
        errorCode = "cancelled",
        errorMessage = "Print preview capture cancelled.",
    )
  }
}
