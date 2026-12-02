# Copy-Paste х 6

Copy-Paste х 6 brings your regular clipboard and five saved text slots into one macOS panel. The goal is to reduce the time and effort needed to retrieve frequently or repeatedly used text, without disrupting your existing working habits.

## Why use it

- **Keep the text you reach for most.** Save recurring replies, links, or phrases. They’re still there after you copy something else or quit the app.
- **Paste where you left off.** Open the panel with **Control+Shift+V**, pick a saved snippet, then press **⌘V** in the app you were using.
- **Keep reusable text current.** Edit a saved snippet when a detail changes so the updated version is ready the next time you need it.

Your saved text stays on your Mac.

## Get started

1. On a Mac with Xcode, open `QuickClipboard.xcodeproj`, select **QuickClipboard** and **My Mac**, and press **⌘R**. If an earlier copy is running, quit it from the **Clipboard** menu first.
2. Copy some text and press **Control+Shift+V** to open the panel. Choose **Save Clipboard…** and click a numbered slot. If the slot already has text, choose **Replace** to save over it.
3. When you need the text again, open the panel, click the slot, and press **⌘V**.

## Build and test

The project targets macOS 15.0, uses ad-hoc signing, and has no external package dependencies. Press **⌘U** in Xcode to run the tests, or run this from the directory containing the Xcode project.

```bash
xcodebuild -project QuickClipboard.xcodeproj -scheme QuickClipboard \
  -configuration Debug -destination 'platform=macOS' test
```

[Product requirements](PRD.md) · [Acceptance and regression tests](Test.md)
