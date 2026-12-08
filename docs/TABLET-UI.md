# Tablet / split UI analysis

This document records what a tablet-friendly ("split") OrangeFox UI would
require, and what this tree does today.

## Current theme architecture

OrangeFox's theme is a phone layout authored for a **1080-wide canvas**:

| Item | Value |
|---|---|
| Theme files | 354 under `gui/theme/portrait_hdpi` |
| `ui.xml` | 52 lines, `<resolution width="1080" height="1920" />` |
| `resources/vars.xml` | 651 lines, `screen_w = 1080`, `center_x = 540` |
| `pages/templates/base.xml` | 481 lines (frame: status bar, content, navbar) |
| `pages/templates/navbar.xml` | 535 lines (bottom bar) |
| `pages/main.xml` | 243 lines (startup actions) |

At runtime `gui/pages.cpp` scales the theme to the framebuffer:

```
scale_w = fb_width  / ui.xml width
scale_h = fb_height / OF_SCREEN_H
```

On this tablet (`1600x2560`) that is `1.4815` on both axes with
`OF_SCREEN_H = 1728`. The UI fills the panel correctly - it is simply a phone
layout enlarged, which is why rows and text look big on a 12.1" screen.

There is no tablet, landscape or split mode in the theme: a search of the
fox_12.1 theme for `tablet`, `split`, `landscape`, `sidebar` or a second column
finds nothing. The file manager is a single list (`gui/fileselector.cpp`), and
the bottom bar is a horizontal set of buttons.

## What "split UI" would take

A real two-pane tablet layout is not an XML switch; it needs both theme and
C++ work:

### Phase 1 - theme only (portrait 1600x2560)

1. Override `ui.xml` with `width=1600` and a matching `OF_SCREEN_H`, so the
   design canvas is the panel and text is no longer upscaled.
2. Override `resources/vars.xml`: `screen_w = 1600`, `center_x = 800`, and the
   row/button metrics.
3. Re-author `pages/templates/base.xml` for a two-column frame:
   - left navigation rail (~320 logical px) with the four nav items stacked
   - right content area (~1280 px)
4. Re-author the pages whose elements are positioned with fixed 1080-era
   coordinates (the majority of the 354 files).
5. Reduce font sizes in `themes/font.xml`.

Risk: the theme is loaded as a whole. A malformed page can leave recovery
without a usable UI, so each iteration has to be flashed and tested.

### Phase 2 - C++ (true split file manager)

The file selector renders one list. To show a list plus a details/preview pane
(or two independent panes) requires changes in:

- `gui/fileselector.cpp` / `.h` - two views or a details model
- `gui/pages.cpp` - page parsing for the second pane
- `gui/action.cpp` - focus handling between panes

That is a separate recovery-UI project, not a device-tree change.

## What this tree does today

- Renders the stock OrangeFox theme at the panel's native aspect with uniform
  scaling (`OF_SCREEN_H = 1728`), no stretching.
- Does not force rotation: OrangeFox only ships a portrait theme, so a rotated
  build would show the portrait layout sideways.
- Documents `TARGET_SCREEN_DENSITY`: it does not affect the theme scale.

A smaller "centered" rendering is possible by overriding `ui.xml` to a larger
design width and using `TW_X_OFFSET` / `TW_Y_OFFSET`, but it leaves unused
borders around the theme; it is not a tablet layout.

## Recommendation

Do Phase 1 as a separate, device-tested branch (one page at a time, starting
with `base.xml` + `navbar.xml` + `vars.xml`), keeping the current theme as the
fallback. Phase 2 only if a two-pane file manager is actually wanted.
