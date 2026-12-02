# Test.md — Quick Clipboard V1.0

- **Status** · MVP acceptance plan
- **Reference setup** · macOS Sequoia 15.3.1, Xcode 16.2, QuickClipboard scheme

The kickoff reports five passing PoC XCTest cases and a successful Mac smoke test. Eight storage XCTest cases passed on Linux. The user confirmed that 1.0.1 works on their Mac. Results for the full native XCTest suite and the manual cases below have yet to be recorded. Use synthetic data, isolated slot storage, and a fresh fixture for each test. In XCTest, prefer private pasteboards or injected clipboard and storage failures. Run tests that touch the real system pasteboard serially.

## Fixtures

- **A** · `Apple`, the current clipboard in the basic save fixture.
- **B** · `Orange`, the previously stored text in slot 2.
- **C** · Multiline text with leading and trailing spaces, accented characters, an emoji sequence, and a URL with query parameters. Include a variant longer than the card preview.
- Non-text fixtures · Empty board, empty text, rich text with plain text, rich-only data, an image, and a disposable Finder file. Record pasteboard representations and change count when checking read-only actions.

## Automated tests

| ID | Scope | Action | Expected |
|---|---|---|---|
| A01 | F01, F10 | Preview each clipboard fixture. Compare pasteboard types, values, and change count before and after. | Correct text or empty/unsupported/unreadable status. The preview clips long text at a character boundary. All original representations survive. |
| A02 | F02, F10 | Start without a slot file. Assign different values across all five slots and reload. | Five initially empty, numbered slots. Stable IDs and independent values after reload. |
| A03 | F04, F10 | Save from the clipboard into an empty slot. In fresh fixtures, accept and decline **Replace** for slot 2. Repeat with C and rich text with a plain-text representation. | Only the chosen slot changes on commit. The full captured plain text is stored and the clipboard stays intact. Declining retains B. |
| A04 | F04, F10 | Attempt to save from empty, no-plain-text, and unreadable fixtures into slot 2. Change the clipboard after invoking **Save Clipboard…** in a separate case. | Invalid input shows a status and protects B. A confirmed save stores the text captured when the action was invoked. |
| A05 | F06, F10 | Edit a long body, create text in an empty slot, and cancel an edit. | The full content commits on save. Cancel discards the draft, and other slots and the system clipboard are intact. |
| A06 | F06, F10 | Cancel and confirm **Clear** in separate fixtures. Repeat by deleting all text in the editor and choosing **Save**. | A confirmed clear empties the selected slot. Declining preserves the committed state, and an editor draft remains available when its confirmation is declined. |
| A07 | F05, F10 | Seed B or C directly into isolated storage. Click the populated slot, then use an independent empty-slot fixture. Inject a pasteboard write failure. | Success writes the exact full plain text and dismisses the shelf. An empty selection makes no write. Failure is visible, the shelf stays open, and stored values are intact. |
| A08 | F02, F04, F06, F10 | Save, replace, edit, and clear, reloading storage after each action. Test versions with and without legacy names, a failed write, and an unreadable file. | Successful changes survive reload. Old text loads and the next save omits legacy names. A failed commit leaves the prior values available and reports the error. An unreadable file is reported and protected from overwrite. |

Adapt the existing five PoC tests to the MVP clipboard interface. Keep F05 fixtures independent of F04 so a save regression cannot obscure a retrieval regression.

## Manual checks on the target Mac

| ID | Scope | Steps | Pass condition |
|---|---|---|---|
| M01 | F01, F02, F04–F10 | In TextEdit, copy C. Leave the caret in the document. Open the shelf, save to slot 2, edit its text, close the editor, click slot 2 and immediately press **⌘V**. | The full edited text appears at the original caret with no refocusing click. The first card click succeeds and the shelf closes. |
| M02 | F04, F06, F09, F10 | With slot 2 occupied, decline **Replace** once and confirm it once. Edit and cancel with **Cancel** and Escape. Dismiss the shelf with an unsaved draft. Confirm **Clear**. | The save affects only slot 2. Drafts are discarded as specified. Clearing empties the selected slot. Clipboard is intact through these actions. |
| M03 | F01, F07, F09, F10 | Use the hotkey to open the shelf twice with different clipboard values. While it is open, copy new text in the prior app and observe card 0. Click card 0. Dismiss in separate runs with Escape, an outside click, and the hotkey. | Card 0 reflects the current clipboard when opened and after it changes. Opening, viewing, clicking card 0, and dismissing leave the native clipboard intact. |
| M04 | F05, F09, F10 | Paste through a saved card in TextEdit and an installed browser’s address bar. Try Safari and Chrome where installed. Repeat ten times per tested app. Use a long fixture and also click an empty slot. | The first click copies the complete text and immediate **⌘V** lands at the prior caret every time. The empty slot leaves the clipboard intact and the shelf open. |
| M05 | F01, F04, F10 | Copy styled text in TextEdit, an image in Preview, and a file in Finder. For each, open and dismiss the shelf and paste into a compatible destination. Attempt F04 with image-only or file-only clipboard data. Try normal **⌘C**, **⌘X**, and **⌘V** with the shelf open, closed, and the app quit. | Formatting, image, and file operations survive. Data without a plain-text representation cannot erase a saved slot. Standard commands still work. |
| M06 | F02, F04, F06, F10 | Populate all five slots with distinct values. Edit one and clear another. Quit from the menu bar, relaunch, then reboot and reopen the app. | Slot order, contents, and the cleared state survive both checks. A saved slot still pastes its full value. |
| M07 | F07, F09 | Launch from Xcode and Finder. Open and quit via the menu bar. Hold and release the hotkey. Try a deliberate shortcut conflict and then quit. | No launch window or Dock icon. The shortcut toggles once on release. Registration failure is visible, menu toggle still works, and quit releases the binding. Record the keyboard layout and any unexpected permission prompt. |
| M08 | F06, F08, F09 | Open on each available display. In a multi-display setup, put the keyboard caret and pointer on different screens. Try bottom and side Dock positions. Click Edit and type or paste text immediately, close the editor, and retrieve a snippet. | Six readable cards fit in one row, bottom-centered on the display in use and within its visible area. The editor takes keyboard input and releases focus, and retrieval still pastes at the intended caret. |

## Gates and results

- **One-slot check before expansion.** Run M01, the editor and clear checks from M02, and the relaunch portion of M06 with the first implemented slot.
- **MVP release check.** All automated cases and applicable Mac checks pass. No unresolved slot data loss, unintended clipboard changes, or incorrect paste destination. Record unavailable browser or display setups and any unverified behavior.
- For each run, record the case ID, app build, macOS build, Xcode version, and **Pass**, **Fail**, or **Skipped**. For deviations, record the relevant app, keyboard layout, display setup, and observed behavior.
