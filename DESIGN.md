# xpenses design direction

Data for UI work, read before `antislop` (the filter). Every rule below has its reason; a change keeps a reason too.

## Read

Reading this as: an iPhone pocket ledger for people who live in several currencies, in a native iOS 26 language with one ink color and one highlight, dial ENERGY 2 / RHYTHM 2 / MOTION 1.

Who: one person logging their own spending several times a day, often away from home, often in two or three currencies (lari, dollars, rubles, USDT). They open the app for seconds. The product is the moment of writing a purchase down, and seeing where the money went is the reward.

## Identity

- **Pocket ledger.** A paper expense book, made fast. Amounts are the content; everything else stays quiet so the numbers read first.
- **Ink.** One brand color, indigo ink `#3B2FE0`, the color of a ballpoint in a ledger. It marks what the app owns: selected tabs, primary buttons, the balance card, the screenshot backgrounds.
- **Highlighter.** One accent, lime `#C6F23E`, used only where money is being written down right now: the + capture button, today's bar and today's total. Nowhere else. Text on lime is ink, never white.
- **Currency stamp (the motif).** A currency code set as a small stamped tag: bold, rounded, 5 pt radius, ink outline or ink fill (`CurrencyTag`). It appears wherever money is not in the main currency: wallet cards, transaction rows, the editor amount, the balance card's per-currency line. It is what makes the screens xpenses and nothing else.
- **No gradients, no glow, no mesh.** Solid ink on paper. Depth comes from the system's grouped backgrounds and Liquid Glass on controls.

## Color

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `ink` | `#3B2FE0` | `#8A80FF` | brand tint: selection, primary actions, links |
| `inkFill` | `#3B2FE0` | `#3B2FE0` | large filled surfaces with white text: balance card, paywall, onboarding, widgets |
| `highlight` | `#C6F23E` | `#C6F23E` | capture only: + button, today |
| `income` | `#0A7F4B` | `#2ED18A` | income amounts |
| `expense` | system red | system red | over budget, delete, recording mic |
| neutrals | system grouped backgrounds, labels | same | everything else |

- Category colors are data, not palette: each category keeps the user's color so it can be told apart in lists and charts. Too dark category colors draw as gray in charts.
- Contrast (antislop contrast-check): white on `inkFill` 7.87:1; ink `#1B1464` on lime 12.15:1; lime on `inkFill` 6.06:1; `ink` dark on `#1C1C1E` 5.36:1; `income` light on white 5.06:1. Secondary text uses system secondary label colors, never custom grays.

## Type

- SF Pro for text, SF Pro Rounded bold with monospaced digits for amounts. Reason: native Dynamic Type for reading, rounded digits stay friendly and legible at 40+ pt and don't jump while they change.
- Sentence case everywhere. No uppercase labels with tracking.

## Shape and depth

- Radii: 26 content cards, 18 keys and tiles, 5 currency stamps, circles for round controls. Three radii, each for one kind of thing.
- Shadows: none on content. The system draws glass shadows on controls.
- Liquid Glass only on the controls layer, as iOS 26 intends: tab bar, + button, toolbar buttons, the editor's type picker. Content (cards, chips, keypad, onboarding) stays solid.

## Layout

- One focal point per screen: Overview = the balance card, Transactions = today, Analytics = the month's total in the chart, Editor = the amount.
- RHYTHM 2: screens share the grouped-card system, with one break each (the ink balance card, the full-width chart).
- Subcategories: picked as a row of capsule chips under the category grid once their category is chosen, in the category's color when selected. Totals roll up to the category; Analytics lists the subcategories under it.
- Tab bar: four tabs in a glass capsule and a separate lime + the user can move left, centre or right.
- Where the system stands its bar on the side (iPhone Duo, iOS 27.1 `verticalBarEdge`), the tabs stand in the strip it keeps for it as a column of icons, the lime + under them, at the bottom of the strip under the thumb. The system puts the toolbar buttons at the top of that strip; the column stands on their line, 6 pt inward of the strip's middle, and the + keeps as far from the bottom of the screen as from its side. The glass capsule takes its corner radius with every frame, so a released hold never shows it square.

- App lock (optional, Settings): the app's own 4-digit passcode, Face ID or Touch ID asked first. The pad uses the editor's keys (solid, radius 18, rounded digits) and ink dots; a wrong code shakes the dots with an error haptic. The biometric button sits left of 0 (an empty cell without biometrics) and delete right of it, dimmed while there is nothing to delete. "Forgot passcode?" falls back to the iPhone passcode. In landscape the title and dots stand beside the pad.
- Overview: the user hides and reorders its sections (by default balance, quick add, recent, wallets, last 7 days, top categories) from the toolbar's edit button; sections a later version adds come in at the end, shown.

## Motion

MOTION 1: system transitions, numeric text transitions on amounts, haptics on save and on category pick. No loops, no entrance animations. Reduce Motion is respected by the system transitions.

## Icons

SF Symbols, filled, chosen for the thing they name (basket for groceries, mic for voice). No sparkles, stars or bolts as decoration.

## Copy

Plain, short, specific: "Log expenses without opening the app", never "seamless" or "powerful". No em dashes. No invented numbers, ratings or users anywhere, including screenshots.

## App Store screenshots

Backgrounds: ink, paper, or near-black, all solid. Caption in SF Pro Rounded heavy; the one key phrase in lime on ink and on near-black, in ink on paper. Real app screens from `-demo`.
