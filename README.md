[English](README.en.md) | **Русский**

# INCY VPN для Omarchy

Виджет для верхней панели [Omarchy](https://omarchy.org/), который показывает статус VPN-клиента **INCY** и позволяет быстро открыть или скрыть окно INCY прямо из бара.

## Возможности

- Показывает состояние VPN в панели: подключён, отключён, идёт подключение или INCY не установлен.
- По клику на иконку щита открывает окно INCY, повторный клик — скрывает его.
- Окно INCY показывается как небольшой плавающий попап рядом с панелью (поверх рабочих столов).
- Плагин только читает статус и управляет показом окна — он **не подключает** и **не отключает** VPN сам.

## Требования

- [Omarchy](https://omarchy.org/) (Hyprland + Omarchy shell)
- Установленный [INCY VPN](https://incy.ai/) (`/usr/bin/incy`)

## Установка

1. Установите плагин:

```bash
omarchy plugin add https://github.com/FostikPts/omarchy-incy --enable
```

2. Добавьте правило окна в `~/.config/hypr/windows.lua`, чтобы окно INCY открывалось компактным попапом под баром (без заголовка и кнопок окна):

```lua
-- INCY (VPN client): keep the full app a small floating window near the top
-- instead of a full-screen tiled window. The bar button opens/hides this
-- window through plain `incy` (no connect deep link).
o.window({ class = "^(java-lang-Thread|[iI]ncy)$", title = "^INCY$" }, {
  float = true,
  pin = true,
  size = { 520, 760 },
  move = { "(monitor_w-520-24)", "56" },
  border_size = 1,
  rounding = 12,
  ["hyprbars:no_bar"] = true,
})
```

3. Примените конфиг Hyprland:

```bash
hyprctl reload
```

После этого добавьте виджет «INCY» на панель (если он не появился автоматически) через настройки панели Omarchy.

## Как это работает

- `bin/incy-status` читает локальное состояние INCY (процесс, интерфейс `tun_incy`, xray-процесс, настройки) и отдаёт JSON для виджета.
- Клик по иконке проверяет текущее окно INCY через `hyprctl clients` и показывает/скрывает его.
- Подсказка на иконке показывает статус подключения, имя сервера и действие по клику.

## Файлы

- `Panel.qml` — виджет панели
- `Model.js` — разбор статуса и выбор иконки/подсказки
- `bin/incy-status` — скрипт чтения статуса INCY (без изменений VPN-состояния)
- `i18n/` — строки интерфейса (русский/английский)

## Лицензия

MIT
