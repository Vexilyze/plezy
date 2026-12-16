# Plezy 2.26.1+166

This production rebuild includes upstream `main` through `b3d4e66da`. Upstream main has received no new commits since build 165, so both builds have the same playback behavior. [Upstream revision](https://github.com/edde746/plezy/commit/b3d4e66da12e340c8653c777f85aef5bb777ad97)

On Android TV, Plezy returns to Home after 30 minutes away and clears the sleep timer when the device enters standby. Opening Home after a long break preserves newer watch progress from another device.

Vex Updates delivers the signed APK for each device’s processor as an in-place update. This independent fork appears as **Plezy** and uses package `com.vexilyze.tv` with Android version code **166**. [Fork release documentation](https://github.com/Vexilyze/plezy/blob/vexilyze/android-tv/docs/fork/RELEASING.md)
