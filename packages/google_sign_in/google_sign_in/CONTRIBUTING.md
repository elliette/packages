# App configuration

Manual end-to-end testing of `google_sign_in` requires configuring the example
app with a Google Cloud project that has OAuth clients for the platforms you are
testing. The example app currently has placeholder information (in files such
as `Info.plist`) corresponding to a project that no longer exists.

Googlers: please refer to the internal documentation for configuring the shared
test project and a test account.
<!-- TODO(elliette): Add internal go-link. -->

## Setting up a Google Cloud project

1.  Create a Google Cloud project, and enable the
    [People API](https://developers.google.com/people/), which the example app
    calls after the user grants access to their contacts.
2.  Configure the project's OAuth consent screen with an **External** audience,
    and leave its publishing status as **Testing**. Add the Google accounts you
    will sign in with as **test users**. We recommend using a test account
    rather than your personal account.
3.  Create a **Web application** OAuth client, with `http://localhost` and
    `http://localhost:7357` as authorized JavaScript origins. Web uses this
    client ID as the client ID, and Android, iOS, and macOS use it as the
    server client ID.

## Configuring the example app

Configure client IDs in each platform's files, as described below, rather than
in `example/lib/main.dart`. Setting `serverClientId` in `main.dart` breaks the
web version of the example, which doesn't support it.

Don't include your client IDs in pull requests.

### Android

1.  Get the SHA-1 of the debug key on the machine you build on. Every machine
    has a different debug keystore, so each machine needs its own Android
    OAuth client.

    ```sh
    keytool -list -v \
      -keystore ~/.android/debug.keystore \
      -alias androiddebugkey \
      -storepass android \
      -keypass android | grep SHA1
    ```

2.  Create an **Android** OAuth client with the package name
    `io.flutter.plugins.googlesigninexample` and the SHA-1 from the previous
    step. You don't need this client's ID; Google matches it using the package
    name and SHA-1.
3.  In `example/android/app/src/main/res/values/strings.xml`, replace
    `YOUR_WEB_CLIENT_ID` with your web client ID. The plugin reads
    `default_web_client_id` and uses it as the server client ID.
4.  Sign in to one of your test users on the Android device before running the
    example.

### Web

1.  In `example/web/index.html`, replace
    `your-client_id.apps.googleusercontent.com` with your web client ID.
2.  Serve the example from the port you added as an authorized JavaScript
    origin:

    ```sh
    flutter run -d web-server --web-hostname localhost --web-port 7357
    ```

3.  Open `http://localhost:7357` in your browser.

### iOS and macOS

Follow the
[README's platform integration instructions](./README.md#platform-integration)
for the platform(s) you are testing.
