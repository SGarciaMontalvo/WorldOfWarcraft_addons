# Design system — Guía del Sacerdote

Captured from the guide's own skin, `tools/wiki/wiki.css` (identical copy in
`docs/wiki/wiki.css`). Obsidian, parchment and gold: the palette the client
uses for its own dialog frames.

The in-game addon does not paint these colours by hand. It reuses the client's
chrome (`Interface\DialogFrame\UI-DialogBox-Gold-*`, `Interface\QuestFrame\*`)
and its font objects (`GameFontNormalLarge`, `GameFontHighlight`,
`GameFontDisableSmall`), so the window inherits the client's own art. This
system is the reference the artboards are drawn against.

## Colour

| Token | Value | Usage |
| --- | --- | --- |
| `--bg` | `#0a0805` | page and window backdrop, near black with a warm cast |
| `--panel` | `#191308` | panel body, inset surfaces |
| `--panel-2` | `#221a0e` | panel highlight, the top of every vertical gradient |
| `--edge` | `#5d4720` | the one visible border, gold-brown |
| `--edge-soft` | `#3c2e16` | internal dividers, table rules |
| `--gold` | `#d8b25c` | headings of the third level, active states |
| `--gold-soft` | `#f1dda7` | primary headings, links, the top of gold gradients |
| `--gold-dim` | `#9a7c38` | labels, small caps metadata, bullet diamonds |
| `--parch` | `#e7d7b2` | body text |
| `--parch-dim` | `#b3a180` | secondary text, captions |
| `--parch-faint` | `#8a7a5e` | footnotes, disabled text |
| `--danger-soft` | `#e0574f` | risk and error accents |
| `--ok-soft` | `#b9d98a` | confirmations |
| `--warn` | `#d8a33c` | caveats |

Discipline colours, used for spec chips and card edges:

| Token | Value | Usage |
| --- | --- | --- |
| `--disc` | `#f2ead6` | Discipline, icon background and chip |
| `--holy` | `#f6e9a8` | Holy, icon background and chip |
| `--shadow` | `#9482c9` | Shadow, icon background and chip |

## Typography

| Token | Value | Usage |
| --- | --- | --- |
| `--serif` | `"Palatino Linotype", "Book Antiqua", Palatino, Georgia, "Times New Roman", serif` | all body copy and headings |
| `--ui` | `"Trebuchet MS", "Segoe UI", system-ui, -apple-system, sans-serif` | small caps labels, metadata, buttons |
| `--mono` | `"Cascadia Mono", "DejaVu Sans Mono", Consolas, monospace` | spell and command names |

Rules: `h1` and `h2` are small caps in `--gold-soft` with a 0 1px 0 black text
shadow; `h2` carries a `◆` diamond in `--gold-dim` before it; `h3` is small
caps in `--gold`; every uppercase label is `--ui` at 0.62–0.74 rem with
0.05–0.16 em letter spacing. Body sits at 16 px with line-height 1.62.

## Spacing, radius, shadow

| Token | Value | Usage |
| --- | --- | --- |
| `--r` | `3px` | every panel and chip radius; 2px for chips, 4–6px for cards |
| `--max` | `1180px` | content measure |
| gap | `0.9rem` | grid gutter between cards |
| panel padding | `0.95rem 1.1rem` | inner padding of a panel |

Shadows are hard and warm, never soft grey: `0 2px 0 #000` under bars,
`inset 0 1px 0 rgba(241,221,167,.14)` as a top highlight,
`0 18px 60px rgba(0,0,0,.6)` under the whole layout.

## Components

| Component | Rule |
| --- | --- |
| Panel | vertical gradient `--panel-2` → `--panel`, 1px `--edge-soft`, `--r`, inner top highlight |
| Section title | `--ui`, 0.68 rem, 0.15 em tracking, `--gold-dim`, followed by a hairline that fades right |
| Diamond bullet | `◆` in `--gold-dim` as the `h2` marker and as the empty-thumbnail emblem |
| Note | 1px border in the accent colour at 45% alpha, 10% tinted background, small caps tag |
| Card | left border 3px in the discipline colour, gradient body, gold heading |
| Gold button | gradient `--gold-soft` → `--gold`, dark text `#0f0b06`, 1px `--gold-dim` |
| Table | header gradient `#2c2112` → `#1d160c`, rules `--edge`, row hover at 5% gold |

## Self-check

Every artboard uses only the tokens above; the three discipline colours are the
only saturated accents, and no artboard introduces a new hue, a rounded pill, a
soft shadow or a sans-serif heading.
