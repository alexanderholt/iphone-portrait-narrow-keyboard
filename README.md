# iphone-portrait-narrow-keyboard

**Centered** is a personal iPhone Duo keyboard. When the phone is open, the keys stay in the middle at about iPhone Pro width, in portrait and landscape. When it's closed, they fill the width.

![Preview drawn from the layout code](preview.png)

## Install

You need a Mac with a version of Xcode that supports the iOS version on your phone.

1. Open `CenteredKeyboard.xcodeproj`.
2. In Xcode › Settings › Accounts, add your Apple account.
3. Select the project in the sidebar. Under Signing & Capabilities, choose your team for **both** targets: `CenteredKeyboard` and `CenteredKeyboardExtension`.
   If Xcode says the bundle identifier is taken, change it. The extension's must be the app's plus `.keyboard`.
4. Connect the iPhone and turn on Settings › Privacy & Security › Developer Mode.
5. Pick your iPhone at the top of Xcode and press Run.
   If the phone doesn't trust the app, allow it in Settings › General › VPN & Device Management.
6. On the iPhone: Settings › General › Keyboard › Keyboards › Add New Keyboard › **Centered**.
7. In any text field, hold the globe key and pick **Centered**.

With a free Apple account, the app stops working after 7 days. Press Run again to renew it.

## Use

- Change the width: hold **123**, then tap − or +.
- Move the cursor: hold space and slide.
- Caps lock: double-tap shift.

If the wrong layout shows up, hold **123** and note the numbers in the strip. They show what the phone reports.

## Code

- `Core/`: width, key positions and typing rules. Test with `swift test`.
- `Keyboard/`: the keyboard itself.
- `App/`: the small app that carries it.
