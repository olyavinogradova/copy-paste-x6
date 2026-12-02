# Quick Clipboard PRD

- **Release** · MVP 1.0.1, build 2
- **Status** · Implemented and confirmed working on the user's Mac
- **Platform** · Native macOS menu bar app. Deployment target macOS 15.0.

## Product goal

Make frequently reused text easy to save, edit, and paste across Mac apps. Users can keep five snippets beside their system clipboard and access them from a global shortcut. Retrieving a snippet puts it on the clipboard, ready to paste with **⌘V** at the original caret. Standard macOS copy, cut, and paste continue to work.

## MVP acceptance criteria

| ID | Feature | Acceptance criteria |
|---|---|---|
| F01 | Clipboard preview | The read-only system card shows a short plain-text preview or a status for empty, unsupported, or unreadable content. It refreshes on opening and while the panel is visible when the clipboard changes. Viewing the card preserves every clipboard representation. |
| F02 | Five numbered slots | First launch shows five empty slots numbered 1–5. Each holds its own text. Ordinary copying leaves saved slots intact. |
| F04 | Save clipboard text | **Save Clipboard…** captures the full plain-text value at the moment it is clicked. The user then clicks a slot, and an occupied slot requires **Replace** confirmation. Saving keeps the panel open with feedback and preserves the native clipboard. Cancel, unavailable input, and failed saves preserve all slots. |
| F05 | Retrieve a snippet | Clicking a populated slot copies its full plain text and closes the panel. The user presses **⌘V** in the prior app. Clicking an empty slot keeps the panel open and preserves the clipboard. A write failure keeps the panel open and reports that the clipboard may have changed. |
| F06 | Edit or clear a slot | **Edit** opens a popover focused on the full multiline text. **Save** commits the text, **Cancel** discards the draft, and **Clear…** empties the slot after confirmation. Saving empty text over an occupied slot uses the same confirmation. Declining a clear preserves the draft and the saved value. |
| F07 | Global shortcut | **Control+Shift+V** toggles the panel once per keypress. The **Clipboard** menu offers **Toggle Clipboard Panel** as a fallback and reports shortcut registration failure. |
| F08 | Panel layout | The panel sits at the bottom center of the active display within its visible area. One row shows the system clipboard and five saved cards. Each saved card shows its number and a short preview or empty state. The light appearance uses a paper-white panel and a shared style for the saved cards. |
| F09 | Menu bar and focus | **Clipboard** appears in the menu bar and shows the running version and **Quit Quick Clipboard**. Launch shows no main window or Dock icon. Clicking outside or using the shortcut closes the panel. Escape dismisses the editor or slot picker first. Retrieval works on the first click and returns focus to the prior app for manual paste. |
| F10 | Local persistence | All five slots persist across quit, relaunch, and Mac restart. Usual macOS clipboard operations continue to support text, rich text, images, and Finder files. The app persists slot numbers and committed text locally. |

### Content and storage rules

- Saved text preserves whitespace, line breaks, Unicode, and URLs as supplied. Rich content can be saved when the clipboard provides a plain-text representation. Only the card preview is shortened.
- Slot files live at `~/Library/Application Support/Quick Clipboard/slots.json`. Earlier files load their snippet text and omit legacy slot names on the next save. A missing file starts with empty slots. Atomic writes preserve the last committed state if a save fails. An unreadable existing file produces an error and is protected from replacement.
- Save, Cancel, and Clear in the editor preserve the system clipboard. Closing the panel discards any unsaved editor draft in 1.0.1.

## Validation

The user confirmed that 1.0.1 works on their Mac. Eight storage tests passed in Linux, including loading old slot files and preserving saved text on write failure. The [test plan](Test.md) lists the full macOS acceptance run and the remaining verification.

## Proposed editor improvement

Keep editing in the clipboard panel with a single wide text view focused on the snippet. **Save** or **⌘Return** commits and returns to the cards. **Return** adds a line. **Cancel** or **Escape** discards the draft. Clicking outside closes the panel and keeps the draft for reopening that slot during the same app session.

## Scope for later releases

V1.1 contains **F03** permanent and temporary slot types, **F11** per-slot shortcuts, and **F15** changing slot type. **F16** LinkedIn URL cleaning remains planned for V1.2. Clipboard history, auto-paste, clipboard restoration, built-in analytics, accounts, and cloud sync are outside MVP scope.
