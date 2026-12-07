package com.edde746.plezy

import android.content.Context
import android.content.Intent
import android.os.Looper
import android.os.PowerManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class TvPowerMonitorTest {
  @Test
  fun standbyHistorySurvivesListenerAbsenceAndRejectsAnOldSleepAfterWake() {
    val context = RuntimeEnvironment.getApplication()
    val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
    shadowOf(power).setIsInteractive(true)
    var now = 1000L
    val monitor = TvPowerMonitor(context) { now }
    try {
      val beforeStandby = monitor.standbyGeneration
      assertTrue(monitor.isInteractiveInGeneration(beforeStandby))
      // No Flutter sink is attached during either broadcast.
      shadowOf(power).setIsInteractive(false)
      context.sendBroadcast(Intent(Intent.ACTION_SCREEN_OFF))
      shadowOf(Looper.getMainLooper()).idle()
      assertFalse(monitor.isInteractiveInGeneration(beforeStandby))
      assertEquals(1L, monitor.standbyGeneration)

      // Refresh and duplicate delivery must not invent another standby.
      now = 2000L
      monitor.snapshot()
      context.sendBroadcast(Intent(Intent.ACTION_SCREEN_OFF))
      shadowOf(Looper.getMainLooper()).idle()
      assertEquals(1L, monitor.standbyGeneration)

      shadowOf(power).setIsInteractive(true)
      context.sendBroadcast(Intent(Intent.ACTION_SCREEN_ON))
      shadowOf(Looper.getMainLooper()).idle()
      val resumed = monitor.snapshot()
      assertEquals(true, resumed["isInteractive"])
      assertEquals(1000L, resumed["lastStandbyAtEpochMs"])
      assertEquals(2L, resumed["sequence"])
      assertFalse(monitor.canSleep(beforeStandby))
      assertTrue(monitor.canSleep(monitor.standbyGeneration))
    } finally {
      monitor.disposeForTesting()
    }
  }

  @Test
  fun snapshotDetectsStandbyBeforeBroadcastAndFocusCheckDoesNotPublishOffThread() {
    val context = RuntimeEnvironment.getApplication()
    val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
    shadowOf(power).setIsInteractive(true)
    val monitor = TvPowerMonitor(context)
    try {
      val updates = mutableListOf<Map<String, Any?>>()
      monitor.onChanged = updates::add
      val generation = monitor.standbyGeneration
      shadowOf(power).setIsInteractive(false)
      assertFalse(monitor.isInteractiveInGeneration(generation))
      assertTrue(updates.isEmpty())
      assertFalse(monitor.canSleep(generation))
      assertEquals(1L, monitor.standbyGeneration)
      assertEquals(1, updates.size)
      assertEquals(false, updates.single()["isInteractive"])
    } finally {
      monitor.disposeForTesting()
    }
  }
}
