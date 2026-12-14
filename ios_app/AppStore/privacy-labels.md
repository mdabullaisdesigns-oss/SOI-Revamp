# App Privacy answers for App Store Connect

App Store Connect › the app › App Privacy. These answers match `SOI/Resources/PrivacyInfo.xcprivacy`.

**Do you or your third-party partners collect data from this app?** Yes.

Only one thing sends personal data off the phone: the Contact form, when someone chooses to write to Spirit of Islam.

| Data type | Collected | Linked to the user | Used for tracking | Purpose |
|---|---|---|---|---|
| Contact Info › Name | Yes | Yes | No | App Functionality (to reply; and the name on a Google or email account) |
| Contact Info › Email Address | Yes | Yes | No | App Functionality (to reply; and for Google or email sign-in) |
| Identifiers › User ID | Yes | Yes | No | App Functionality (the Firebase account for Google or email sign-in) |
| User Content › Customer Support | Yes | Yes | No | App Functionality (to reply) |

Everything else is **not collected**:
- Sign in with Apple: the name and the private Apple ID stay on the device. They are not sent to any server.
- Google and email sign-in: the account (name, email, a user ID and, for Google, the profile photo link) is kept in the
  same Firebase project as the Android app. Accounts can be deleted inside the app (Profile › Delete account).
- Reading progress, saved articles and quotes, quiz answers, gems, downloads, the listening position: on the device only (and the widgets read them through the App Group).
- No analytics, no crash reporting SDK, no advertising, no third-party SDKs.
- The app fetches the magazine (issues, audio, PDFs, photos) from spiritofislam.co.in. These are ordinary downloads; nothing about the reader is sent with them.
- The new-issue check reads the public list of issues once in a while; it sends nothing about the reader.

**Tracking**: No. The app does not track people across apps or websites and does not ask for App Tracking Transparency.
