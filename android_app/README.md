# Irtiqaa Android

Small signed Android application hosting the existing HTTPS platform in the system WebView. Requires Android8+, an updated Android System WebView/Chrome and Internet access. Login uses the same server username/password; no exchange/API credentials are bundled. Android app cookies are private to the app and separate from Chrome login.

Only INTERNET permission; no storage permission or JavaScript/native bridge. Cleartext, mixed content, local file access, third-party cookies, backup and WebView debugging are disabled. Certificate errors fail closed. External HTTPS sources open in the browser. App-created chat blobs can be exported through the system file picker (4MiB limit). Existing backend trading permissions remain unchanged, including main-account read-only mode. This shell does not run trading algorithms in an Android background service.

Build using Android SDK36 and JDK17+ with Gradle8.14 and AGP8.11.1. `build_release.ps1` loads signing credentials from a Windows DPAPI file under the current user's local application data; secrets never enter source control. Keep the signing key for future compatible updates. Output: app/build/outputs/apk/release/app-release.apk.
