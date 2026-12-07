# Plezy 2.26.1+165

## Android TV playback

- When you return to Plezy after 30 minutes or more away from a video on Android TV, it opens Home. Select Continue Watching to resume at the position your server has for that episode or movie.
- Plezy saves playback progress when you leave. Waking the TV after a long break closes the previous player without reporting its old position again, so watching on another device can take you further ahead.
- If Plezy queued progress while offline, it checks for newer activity on the same item and server profile before syncing. A newer playback timestamp from the server takes precedence.
- Putting the Android TV device into standby clears its active sleep timer, including an end-of-video timer. You can choose a fresh timer on your next play.

## Upstream changes

This fork includes upstream `main` through `b3d4e66da`, including fixes for skipping credits in Watch Together and finishing a video in picture-in-picture. [Upstream Plezy](https://github.com/edde746/plezy)

## Installation

Vex Updates automatically selects the APK for your Android phone or TV. The three signed downloads cover 32-bit ARM, 64-bit ARM and x86-64. The Google TV Streamer 4K in this installation uses the 32-bit ARM download.

This independently maintained build appears as **Plezy**. It uses package `com.vexilyze.tv`, version code **165** and the existing fork signing key for in-place updates. [Fork release documentation](https://github.com/Vexilyze/plezy/blob/vexilyze/android-tv/docs/fork/RELEASING.md)
