<p align="center"><img src="docs/icon.png" width="100" alt=""></p>

# CtrlRueditas

**Switch macOS desktops with Control + mouse wheel on the display under your pointer.** A native menu bar app written in Swift. No third-party dependencies.

[Guía en español](docs/es.md) · [Contributing](CONTRIBUTING.md) · [MIT license](LICENSE)

Point at a display, hold **Control** and scroll down to move right or up to move left. Reverse direction to go back immediately. The app uses the same Control + Arrow shortcuts you can press on your keyboard. It never opens the Mission Control overview to make a switch.

## Build locally

Use macOS 26, Xcode 26 with its command-line tools and Swift 6. From the repository root run:

```sh
make check
```

This runs unit tests and builds a locally signed `.build/CtrlRueditas.app` for the current architecture. Use `make test` for tests only or `make app` to rebuild the bundle. Open the bundle through Finder. The standalone SwiftPM executable expects to be inside the app bundle.

This project uses an ad hoc signature by default. Rebuilding may require renewed privacy approval. For a persistent signing identity, set `SIGN_IDENTITY` to a valid local signing identity when building. The Makefile does not notarize or install anything.

## First run

1. Close other copies. Put the bundle in a stable location before granting access or enabling launch at login.
2. Verify that **Control + Left/Right** works in both directions in macOS. For independent displays, enable separate Spaces in Mission Control and create at least two desktops per display. Check the system shortcuts with the keyboard focus on another display.
3. Allow **Accessibility** for the bundle in System Settings → Privacy & Security, then reopen it if needed. On the first switch, allow **Automation → System Events** for CtrlRueditas. If scroll capture still fails, review Input Monitoring. Check for a conflict with Control + scroll to zoom.
4. Look for **⇆** in the menu bar. The interface is in Spanish. Choose **Configuración** to tune the wheel, **Activado** to pause or **Salir de CtrlRueditas** to quit.

| Setting | Default | Behavior |
|---|---|---|
| Wheel threshold | 4 | Lower values need less movement. At 4, one discrete line or 32 continuous scroll points triggers a switch. |
| Repeat interval | 90 ms | Adjustable from 40 to 240 ms. Applies only to the same direction on the same display. |
| Scroll down | Right | Can be reversed in settings. |
| Launch at login | Off | Opt in with **Abrir al iniciar sesión**. macOS may require approval. |
| Indicator and CSV | Off | Separate, session-only diagnostics. |

## How it works

A Core Graphics scroll event tap handles Control + vertical scroll. Other modifier combinations pass through. The app checks the display and its neighboring desktops, then asks System Events to send Control + an arrow. It checks the final desktop after a burst without blocking further requests on the verification timer.

macOS chooses the destination display. A check after the fact cannot prevent or undo an unexpected switch. A return to the starting desktop cannot prove every intermediate step. If the native shortcut is disabled, an app may handle it instead. The read-only desktop snapshot uses undocumented WindowServer functions, including `CGSCopyManagedDisplaySpaces`. A macOS update can break this. If the snapshot is unavailable, switching is skipped.

## Privacy and removal

No analytics, network client or background helper. The app checks modifier state without recording typed text. With **Diagnóstico → Iniciar registro**, up to 5,000 rows stay in memory until cleared or the app quits. **Detener registro → Exportar CSV…** saves a file only on request. Rows include relative time, display ID, wheel delta, threshold, direction, shortcut and verification status. The indicator measures shortcut submission, not animation progress. Review exports before sharing them.

To remove the app, turn off launch at login, quit, revoke the permissions you granted and move the bundle to the Trash. Preferences use `org.ctrlrueditas.app`. Exported CSV files remain wherever you saved them.

## License

[MIT](LICENSE). The icon is drawn from source by [Tools/Icon.swift](Tools/Icon.swift).
