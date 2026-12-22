# System Monitor for iOS

An app with widgets for iPhone and iPad (iOS 17 or later). The app's interface is in Portuguese, so this page gives the Portuguese labels in parentheses.

| Reading | What it is |
|---|---|
| Temperature (*Temperatura*) | iOS thermal state: Normal, Fair (*Morno*), Serious (*Quente*) or Critical (*Crítico*) |
| CPU | Total device usage, measured over 1 second |
| Memory (*Memória*) | Apps + system + compressed memory, without the cache |
| Battery (*Bateria*) | Level, and whether it is plugged in |
| Storage (*Disco*) | Used and total space |

Sizes: small, medium and large on the Home Screen; circular, rectangular and inline on the Lock Screen.

## Settings

The **Settings** tab (*Ajustes*) applies to both the app and the widget. The widget picks up changes when you leave the app.

- **Theme** (*Tema*): automatic, light or dark, and 6 colors.
- **What to show** (*O que aparece*): turn items on or off, and drag to reorder them.
- **Details** (*Detalhes*): sizes in GB, time of the reading and the ↻ button.
- **Advanced** (*Avançado*): refresh intervals, keep the screen on, warning color limits and restore defaults.

The app passes the settings to the widget through an App Group. If the signature doesn't allow that group, the tab shows a warning and the widget keeps the default settings.

## iOS limits

- **No degrees.** iOS only gives apps the 4 levels above.
- **The widget is not live.** It asks for a new reading every 20 minutes (you can change this), and iOS decides when to run it.
  The widget's ↻ button takes a reading right away. While the app is open, it measures every 2 seconds, which you can also change.

## Install from Windows

Download `MonitorSistema.ipa` from the [latest release](https://github.com/ivuia/monitor-sistema-ios/releases/latest).

The IPA must be signed with your Apple ID. [AltStore Classic](https://faq.altstore.io) does this and can refresh the app over Wi-Fi while AltServer is running on your PC. [Sideloadly](https://sideloadly.io) also signs it and installs it over a cable.

- Keep the app extensions (PlugIns): the widget is one of them.
- With a free Apple ID, the app works for 7 days. After that, refresh it or install it again.
- On the iPhone, turn on Developer Mode and trust your profile in Settings > General > VPN & Device Management.

Open the app once. Then touch and hold the Home Screen, tap Edit > Add Widget and search for "Monitor".

## Build

**Without a Mac (GitHub Actions):** every push to `main` runs the "Gerar IPA" (build IPA) workflow. Download `MonitorSistema` from the run page, under *Artifacts*, and unzip it to get `MonitorSistema.ipa`.

**With a Mac:** install Xcode and run `brew install xcodegen && xcodegen generate`.
In `project.yml`, replace `com.example.monitorsistema` with your own identifier, including in the App Group, and use the same group in `Shared/AppSettings.swift`. Generate the project again, open `MonitorSistema.xcodeproj`, choose your team under *Signing & Capabilities* for the app and widget targets, and run it on your iPhone.

**Test:** the "Testar" (test) workflow goes through the app's screens in the simulator and saves screenshots. It only runs when you start it from the *Actions* tab.
