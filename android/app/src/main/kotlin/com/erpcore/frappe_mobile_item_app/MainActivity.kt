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
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val bluetoothChannelName =
      "com.erpcore.frappe_mobile_item_app/bluetooth_discovery"
  private val discoveryTimeoutMillis = 12_000L
  private val mainHandler = Handler(Looper.getMainLooper())
  private val discoveredDevices = linkedMapOf<String, Map<String, Any?>>()

  private var discoveryReceiver: BroadcastReceiver? = null
  private var pendingDiscoveryResult: MethodChannel.Result? = null
  private var bondReceiver: BroadcastReceiver? = null
  private var pendingBondResult: MethodChannel.Result? = null
  private var pendingBondAddress: String? = null

  private val discoveryTimeoutRunnable = Runnable {
    finishDiscovery()
  }
  private val bondTimeoutRunnable = Runnable {
    finishBonding(success = false)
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
  }

  override fun onDestroy() {
    cancelDiscoveryState()
    cancelBondingState()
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
}
