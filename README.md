# Calculator Widget

A keypad calculator for the Dux Shell bar. Click the pill to open it, and the last answer or error stays visible on your bar.

![Calculator Widget](screenshot.png)

## Install

    dms plugins install calculatorWidget

Then open Settings > Plugins, enable Calculator Widget and add it to your bar.

## Features

- Real keypad with %, 1/x, x², √x and +/-
- Answers and errors shown on the bar pill
- Memory keys and history
- Pin button: keeps the calculator open while you use other windows
- Full keyboard input, plus copy to clipboard
- Matugen colors: with dynamic theming on, the calculator changes with your wallpaper
- Three styles (Dux sync, Deep, Tinted), with adjustable opacity and size

It works like a standard calculator, evaluating left to right.

## Use

| Action | Result |
| --- | --- |
| Left click the pill | Open or close |
| Right click the pill | Copy the displayed number |
| Middle click the pill | Clear |

| Key | Result |
| --- | --- |
| `0-9` `.` `+` `-` `*` `/` `%` | Enter numbers and operators |
| Enter | Equals |
| Backspace / Delete | Delete a digit / CE |
| `C` | Clear |
| F9 | +/- |
| Ctrl+C | Copy |
| Esc | Close |

The pin button in the header keeps the calculator open when you click elsewhere. Click the calculator again to type in it. Esc or the bar pill closes it and removes the pin.

History and memory last until the shell restarts.

## Keyboard shortcut

Bind this command to a key in your compositor:

    dms ipc call widget toggle calculatorWidget

niri example, inside `binds { }`:

    Mod+Alt+C hotkey-overlay-title="Calculator" { spawn "dms" "ipc" "call" "widget" "toggle" "calculatorWidget"; }

## Requirements

Dux Shell 2.2.0 or newer. No external packages. Tested on niri only; reports from other compositors are welcome.

## Manual install

    git clone https://github.com/NotInterested473/dms-calculator-widget ~/.config/dms/plugins/calculatorWidget
    dms restart

## Versioning

MAJOR.MINOR.PATCH: large changes bump the first number, small changes the middle, error fixes the last.

## License

[MIT](LICENSE)
