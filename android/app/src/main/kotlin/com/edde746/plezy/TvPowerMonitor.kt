package com.edde746.plezy

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager
import androidx.core.content.ContextCompat

/** Retains standby history even while no Flutter activity/event listener is attached. */
internal class TvPowerMonitor(
  context: Context,
  private val now: () -> Long = System::currentTimeMillis
) {
  companion object {
    private var instance: TvPowerMonitor? = null

    @Synchronized
    fun getInstance(context: Context): TvPowerMonitor = instance ?: TvPowerMonitor(context).also { instance = it }
  }

  private val context = context.applicationContext
  private val powerManager = this.context.getSystemService(Context.POWER_SERVICE) as PowerManager
  private var interactive = true

  @Volatile private var generation = 0L
  private var sequence = 0L
  private var lastStandbyAt: Long? = null
  var onChanged: ((Map<String, Any?>) -> Unit)? = null

  private val receiver = object : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
      // Record the transition even if Android delivered OFF after the device
      // already woke. A snapshot then reflects its current interactive state.
      if (intent.action == Intent.ACTION_SCREEN_OFF) updateInteractive(false)
      snapshot()
    }
  }

  init {
    ContextCompat.registerReceiver(
      this.context,
      receiver,
      IntentFilter().apply {
        addAction(Intent.ACTION_SCREEN_OFF)
        addAction(Intent.ACTION_SCREEN_ON)
      },
      ContextCompat.RECEIVER_NOT_EXPORTED
    )
    snapshot()
  }

  private fun updateInteractive(value: Boolean) {
    if (interactive == value) return
    interactive = value
    sequence++
    if (!value) {
      generation++
      lastStandbyAt = now()
    }
    onChanged?.invoke(state())
  }

  private fun state(): Map<String, Any?> = mapOf(
    "supported" to true,
    "isInteractive" to interactive,
    "generation" to generation,
    "sequence" to sequence,
    "lastStandbyAtEpochMs" to lastStandbyAt
  )

  fun snapshot(): Map<String, Any?> {
    updateInteractive(powerManager.isInteractive)
    return state()
  }

  val standbyGeneration: Long get() = generation

  // Audio-focus callbacks may run off the main thread. Read the volatile OFF
  // generation and the OS directly without publishing Flutter events here.
  fun isInteractiveInGeneration(expected: Long): Boolean = powerManager.isInteractive && generation == expected

  /** A completion queued before standby must never lock a newly awakened TV. */
  fun canSleep(expectedGeneration: Long?): Boolean {
    snapshot()
    return interactive && (expectedGeneration == null || expectedGeneration == generation)
  }

  internal fun disposeForTesting() {
    context.unregisterReceiver(receiver)
    onChanged = null
  }
}
