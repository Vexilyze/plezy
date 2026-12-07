package com.edde746.plezy

import android.content.Intent
import android.os.Looper
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "television")
class TvPlaybackResumeGuardTest {
  @Test
  fun nativeResumeRequiresFreshPlaybackIntentAfterStandby() {
    val context = RuntimeEnvironment.getApplication()
    val guard = TvPlaybackResumeGuard(context)
    guard.recordPlayIntent(true)
    assertTrue(guard.permitsAutomaticResume())

    // A delayed OFF broadcast can arrive on an already interactive device.
    context.sendBroadcast(Intent(Intent.ACTION_SCREEN_OFF))
    shadowOf(Looper.getMainLooper()).idle()
    assertFalse(guard.permitsAutomaticResume())

    guard.recordPlayIntent(true)
    assertTrue(guard.permitsAutomaticResume())
    guard.recordPlayIntent(false)
    assertFalse(guard.permitsAutomaticResume())
  }
}
