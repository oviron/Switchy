<div align="center">

<a href="https://github.com/oviron/Switchy"><img src="https://raw.githubusercontent.com/oviron/oviron/main/brand/banner-Switchy.jpg" alt="Switchy: switch the keyboard layout with Caps Lock on Windows" width="100%"></a>

# Switchy

**English** · [Русский](README.ru.md)

<p>
<a href="https://github.com/oviron/Switchy/releases/latest"><img src="https://img.shields.io/github/v/release/oviron/Switchy?style=flat-square&color=1FD1B2&labelColor=162B3D" alt="Latest release"></a>
<a href="https://github.com/oviron/Switchy/actions/workflows/build.yml"><img src="https://img.shields.io/github/actions/workflow/status/oviron/Switchy/build.yml?branch=master&style=flat-square&label=build&labelColor=162B3D" alt="Build status"></a>
<img src="https://img.shields.io/badge/Windows-10%201607%2B%20%7C%2011-2B6CB0?style=flat-square&labelColor=162B3D" alt="Windows 10 1607 or later, Windows 11">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2B6CB0?style=flat-square&labelColor=162B3D" alt="MIT license"></a>
</p>

</div>

Switchy changes the keyboard layout when you press Caps Lock. It is a small tray program for people who type in two or
more languages on Windows and want one key for it.

This is a maintained fork of [erryox/Switchy](https://github.com/erryox/Switchy), which was archived in 2024. The keys
are the same; the program behind them was rewritten so that it does not stop working or turn itself off, and it gained
a tray icon and autostart. See [what changed](#what-changed-compared-to-the-original).

**Status:** stable, maintained fork, 64-bit Windows 10 1607 or later and Windows 11.

## What it does

| Keys | Action |
|---|---|
| **Caps Lock** | exactly what your Windows language hotkey does (Alt+Shift by default) |
| **Shift+Caps Lock** (or Caps Lock, then Shift) | toggle the real Caps Lock |
| **Alt+Caps Lock** | turn Switchy off or on; the tray icon is grey while it is off (Caps Lock, then Alt also turns it off) |

## Features

- **Uses your Windows language hotkey**: Alt+Shift, Ctrl+Shift, grave accent, or Win+Space when none is set.
- **Keeps working**: if Windows drops the keyboard hook, Switchy puts it back.
- **Leaves full-screen games alone**: there Caps Lock belongs to the game.
- **Works in administrator windows** if you choose the administrator autostart.
- **One 22.5 KB file**: no installer, no runtime.

## Install

1. Download `Switchy.exe` from the [latest release](https://github.com/oviron/Switchy/releases/latest) and put it in a
   folder where it can stay.
2. Run it. A blue icon with the letter **S** appears in the tray, possibly behind the `^` arrow. Caps Lock now switches
   the layout.
3. Right-click the icon and pick an [autostart option](#running-autostart-exit).

The file is not signed, so SmartScreen may warn about it. To check the download, compare this with
`Switchy.exe.sha256` from the same release:

```powershell
Get-FileHash .\Switchy.exe
```

**Coming from the original Switchy:** exit the old one in Task Manager and run the new exe. The two never run together.
The old copy in `shell:startup` is removed when you enable an autostart option, and the `nopopup` argument still works.

### Requirements

64-bit Windows 10 1607 or later, or Windows 11, with at least two keyboard layouts.

### Permissions

Switchy runs as a normal user. Administrator rights are needed only for the administrator autostart, and Windows asks for
them when you turn it on or off. The keyboard hook looks at Caps Lock, Shift and Alt; other keys pass through, and
nothing you type is stored. Switchy has no network code.

### Running, autostart, exit

Everything is in the tray menu (shown here as text, with the defaults). It is in English or Russian, following Windows.

```text
✓ Enabled                                                        Alt+Caps Lock
  Show layout pop-up
✓ Leave Caps Lock to full-screen games
  ------------------------------------------------------------
  Start with Windows
  Start with Windows as administrator (works in admin windows)
  ------------------------------------------------------------
  Exit
```

- **Enabled**: same as Alt+Caps Lock. Double-clicking the icon does it too. Switchy always starts enabled.
- **Show layout pop-up**: switch through the Win+Space flyout instead of the silent language hotkey.
- **Leave Caps Lock to full-screen games**: while a full-screen app is in front, Caps Lock, Shift+Caps Lock and Alt+Caps
  Lock go to the app, and the tray tooltip says "paused". A maximized window doesn't count, nor does a full-screen video
  on another monitor.
- **Start with Windows**: runs at sign-in as a normal app. It remembers where the file is, so if you move it, turn the
  option off and on again.
- **Start with Windows as administrator**: also works inside windows that run as administrator (admin terminals,
  installers), because Windows does not let a normal app see keys typed there. The exe is copied to
  `C:\Program Files\Switchy` and a logon task named `Switchy` is created, with one UAC prompt. Turning the option off
  removes the task and, [with one exception](#update-and-uninstall), the copy.

Only one autostart option is active at a time.

## Configuration

The menu is all you need. For reference, this is what is behind it:

| Where | What |
|---|---|
| `HKCU\Software\Switchy\Popup` | 1: show the layout pop-up; 0 (default): silent |
| `HKCU\Software\Switchy\SkipFullscreen` | 1 (default): leave Caps Lock to full-screen apps; 0: switch there too |
| `HKCU\Software\Switchy\LastExit` | why Switchy last exited or refused to close, and after how many seconds |
| `Switchy.exe nopopup` | start without the pop-up, whatever the setting says |

The language hotkey itself is a Windows setting: Settings > Time & language > Typing > Advanced keyboard settings >
Input language hot keys.

## How it works

A low-level keyboard hook feeds a small state machine. When Caps Lock is released, Switchy sends the language hotkey you
have in Windows, so the layout changes the way it always did.

Windows silently removes a low-level hook that answers too slowly, and the app keeps running "dead". Switchy re-installs
the hook every 20 seconds and after unlock or resume, and works to never be slow in the first place:

- the hook runs on a high-priority thread of its own and only updates the state machine and posts a message; key
  injection, the tray icon and menus happen on another thread;
- the working set has a hard minimum above its size, so Windows doesn't trim the hook code under memory pressure (a page
  fault from a busy disk is a classic way to miss the deadline);
- the process has above-normal priority, and Windows 11 EcoQoS throttling is off.

## What changed compared to the original

- **Recovers if Windows drops the keyboard hook**, as described above.
- **Fast double Caps Lock no longer disables Switchy.** The original switched layouts by injecting Alt+Shift and could
  read its own injected Alt as a real one on the next press, toggling itself off (likely
  [#14](https://github.com/erryox/Switchy/issues/14)). Switchy now ignores the keys it injects itself, and they go out in one
  `SendInput` call, so a real key cannot land in the middle.
- **Uses your Windows language hotkey.** The original always sent Alt+Shift.
- **Tray icon** shows whether Switchy is on, with a menu for settings and autostart.
- **Stuck-key protection**: if a Caps Lock release is lost (lock screen, UAC prompt), the held Win key of the pop-up mode
  is released about 2 seconds later. If Windows blocks that, Switchy keeps trying for 10 seconds.
- **Caps Lock, then Shift** in pop-up mode toggles Caps Lock and leaves the layout as it was.
- **A second copy exits silently** (also when the running one is elevated) instead of showing an error box.
- **Other programs can't close it** with `WM_CLOSE`; only the tray menu exits.
- **No C runtime**: the exe imports only `kernel32`, `user32`, `shell32`, `gdi32` and `advapi32`, all loaded from
  System32 only.

Issues reported to the original:

| erryox/Switchy | Status in this fork |
|---|---|
| [#14](https://github.com/erryox/Switchy/issues/14) Shift+Caps Lock randomly disables Switchy | fixed: Switchy ignores the keys it injects itself |
| [#15](https://github.com/erryox/Switchy/issues/15) arrows maximize windows (a stuck Win key) | fixed: one Win press per Caps Lock press, released with it; if the release is lost, about 2 s later |
| [#16](https://github.com/erryox/Switchy/issues/16) `nopopup` does nothing | likely fixed: the Windows language hotkey is read instead of always sending Alt+Shift |
| [#11](https://github.com/erryox/Switchy/issues/11) Ctrl+Shift hotkey not supported | fixed |
| [#13](https://github.com/erryox/Switchy/issues/13) Shift+Caps Lock also switches layout | fixed (covered by tests) |
| [#5](https://github.com/erryox/Switchy/issues/5), [#2](https://github.com/erryox/Switchy/issues/2) Caps Lock can't be turned off with "press Shift to turn off" | fixed (Shift fallback) |
| [#8](https://github.com/erryox/Switchy/issues/8) can't find the process, no way to exit | tray icon with Exit |
| [#2](https://github.com/erryox/Switchy/issues/2) "different input method for each app window" | not verified |
| [#6](https://github.com/erryox/Switchy/issues/6) cycle only some layouts (e.g. EN/RU out of EN/RU/UA) | not implemented |

## Limits

- Caps Lock goes through all your layouts in the order Windows has them. Choosing only some of them is not possible yet.
- Without the administrator autostart, Switchy does not see keys while an administrator window is in front.
- The administrator autostart is for an account that is itself an administrator. If Windows asks for another account's
  password, Switchy will start for that account, not yours. There is one such task per computer: when another user turns
  the option on, it replaces yours.
- Keys injected by a less privileged program are ignored when Switchy runs as administrator. Remapping tools running as a
  normal user cannot press Caps Lock for it.

## Update and uninstall

**Update:** choose **Exit** in the tray menu, replace `Switchy.exe` with the new one and start it. With the administrator
autostart, the file to replace is `C:\Program Files\Switchy\Switchy.exe`; then sign in again, or start the task:

```powershell
schtasks /Run /TN Switchy
```

Changes are listed in the [changelog](CHANGELOG.md).

**Uninstall:**

1. In the tray menu, untick the autostart option you use, then choose **Exit**.
2. Delete `Switchy.exe`. The copy that the administrator autostart made in `C:\Program Files\Switchy` goes by itself: at
   once, or at the next restart if Switchy was running from there. Delete the folder yourself if Switchy was running
   from there without administrator rights, or if version 2.2.2 or older turned the option off.
3. Remove the settings:

```powershell
reg delete "HKCU\Software\Switchy" /f
```

## Troubleshooting

**Caps Lock does nothing in some windows.** They probably run as administrator: use **Start with Windows as
administrator**. If the tooltip says "paused", the app in front counts as full-screen.

**Caps Lock works as usual everywhere.** If the tray icon is grey, Switchy is off: press Alt+Caps Lock or double-click
the icon.

**Nothing happens when I run it.** A second copy exits silently. Look for the icon behind the `^` arrow in the tray.

**It closed by itself.** The reason is kept in the registry; please include it in your report:

```powershell
reg query "HKCU\Software\Switchy" /v LastExit
```

Something else? [Open an issue](https://github.com/oviron/Switchy/issues) with your Windows version, your layouts and
your language hotkey.

## Development

Plain C and the Windows API, without the C runtime. Release builds use LLVM-MinGW 20261006 and are reproducible. Any of
these builds the exe:

```sh
CC=x86_64-w64-mingw32-clang ./build.sh   # build/Switchy.exe with LLVM-MinGW
./build.sh                               # the same with MinGW-w64 GCC
msbuild Switchy.sln /p:Configuration=Release /p:Platform=x64   # Visual Studio 2022
```

Tests:

```sh
./build.sh test                          # unit tests of the key state machine, any OS
pwsh tests/live_test.ps1                 # against a running Switchy; elevated shell if it runs as administrator
```

`tests/live_test.ps1` sends synthetic keys (it will flick your layout a few times) and checks layout switching,
Shift+Caps Lock in both orders, Alt+Caps Lock, fast double presses, stuck-key recovery and the single-instance guard.
It needs exactly two layouts in the switching order, and Switchy running, enabled, with **Leave Caps Lock to full-screen
games** on. After a Visual Studio build, add `-Exe .\x64\Release\Switchy.exe`.

CI runs the unit tests with GCC, clang and MSVC, builds with all three, turns the administrator autostart on and off
(`tests/admin_autostart_test.ps1`), and checks that the release exe imports only
the five system DLLs above.

[Contributing](https://github.com/oviron/.github/blob/main/CONTRIBUTING.md) ·
[Security](https://github.com/oviron/.github/blob/main/SECURITY.md)

## Related projects

- [SnipFix](https://github.com/oviron/SnipFix): exact screenshot colours with HDR on. Same idea: one tiny exe, no
  runtime.
- [discord-drover-rs](https://github.com/oviron/discord-drover-rs): proxy for Discord on Windows, in Rust.

## License and credits

[MIT](LICENSE), same as the original. Based on [Switchy](https://github.com/erryox/Switchy) by Max Ignatiev (erryox) and
its contributors. Ignoring keys from less privileged programs is an idea from the ansromanov/Switchy fork.
