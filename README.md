# Android-Dex

This project now lives on in **Terrace**, as its built-in Phone:
[github.com/gameticharles/terrace](https://github.com/gameticharles/terrace)
(`scripts/phone/`, `services/PhoneService.qml`, `modules/bar/PhonePopout.qml`).

Terrace keeps what this project was for (each phone app in a desktop window of
its own through scrcpy virtual displays, the phone's screen, camera, sound,
files, calls and messages) and drops what Omarchy and Hyprland already are: the
Flutter desktop shell, its taskbar and window manager. KDE Connect replaces the
Kotlin companion app for messages, notifications and calls.

What is here is kept as it was in August 2026: `src/desktop_flutter` (the
Flutter desktop), `src/android_companion` (the Kotlin companion) and
`src/java_logic_engine`. `Adb-Device-Manager-2-main/` is the website of the
project this one started from (ADB Device Manager by Shrey113).
