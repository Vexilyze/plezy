package com.edde746.plezy

import android.content.Context

/** Audio focus and surface callbacks can arrive before Flutter handles a TV wake. */
internal class TvPlaybackResumeGuard(context: Context, video: Boolean = true) {
  private val power = if (video && TvDetection.isTv(context)) TvPowerMonitor.getInstance(context) else null

  @Volatile private var playGeneration: Long? = power?.standbyGeneration ?: 0L

  fun recordPlayIntent(play: Boolean) {
    playGeneration = if (play) power?.standbyGeneration ?: 0L else null
  }

  fun permitsAutomaticResume(): Boolean {
    val generation = playGeneration ?: return false
    return power?.isInteractiveInGeneration(generation) ?: true
  }
}
