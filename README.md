# Calculator Widget

A calculator for the Dux Shell bar. Click the pill to open a keypad; the last answer or error stays on the pill.

![Calculator Widget](screenshot.png)

## Features

- Standard calculator with memory keys and history, working left to right
- Answers and errors shown on the bar pill
- Keyboard input
- Matugen colors: with dynamic theming on, the colors change with your wallpaper (the Dark, Light and Black themes change only the accent)
- Themes (Dux sync, Dark, Light, Black), background and foreground opacity, size

## Requirements

Dux Shell 2.2.0 or newer. No external packages. Tested on niri.

## Install

    git clone https://github.com/NotInterested473/dms-calculator-widget ~/.config/dms/plugins/calculatorWidget
    dms restart

Open Settings > Plugins, scan, enable Calculator Widget and add it to your bar.

## Use

- Left click the pill: open or close
- Right click: copy the displayed number
- Middle click: clear
- Keys: 0-9 . + - * / % Enter, Backspace, Delete (CE), C (clear), F9 (+/-), Ctrl+C (copy), Esc (close)

Shortcut command:

    dms ipc call widget toggle calculatorWidget

History and memory last until the shell restarts.

## Versioning

MAJOR.MINOR.PATCH: large changes bump the first number, small changes the middle, error fixes the last.
