# CricLive

A Flutter cricket-score application using Riverpod and interchangeable repositories.

## Data modes

- **Mock:** Run `flutter run` for offline UI development. Mock data is explicitly labeled.
- **Real cricket data:** Run the local Node.js proxy and pass its URL to Flutter. The CricketData API key is never bundled into a Flutter app.

## Run the live-data version on Windows

Install Node.js 20+ and Flutter, then run these commands in PowerShell from the repository folder.

Terminal 1 (enter your CricketData API key privately when prompted):

```powershell
$env:API_CRIC_CRED = [System.Net.NetworkCredential]::new('', (Read-Host 'Cricket API key' -AsSecureString)).Password
node backend/server.mjs
```

The proxy listens at `http://127.0.0.1:8787/matches`. Its first request fetches fresh data, then it serves the cached first API page for 20 minutes. Failed refreshes fall back to the last fetched data, if available. Stop the server with Ctrl+C and remove the key with `Remove-Item Env:API_CRIC_CRED`.

Terminal 2 (Flutter web on the same PC):

```powershell
flutter pub get
flutter run -d chrome --dart-define=CRICKET_API_BASE_URL=http://127.0.0.1:8787
```

For the Android emulator, use `http://10.0.2.2:8787` instead. For a real Android phone connected over USB, enable USB debugging, run `adb reverse tcp:8787 tcp:8787`, and use `http://127.0.0.1:8787`. Local HTTP is allowed only in debug Android builds; use HTTPS for production.

The home screen labels the data **API DATA** in real-data mode. The proxy retrieves one page of up to 25 current matches; some series names, detailed scorecards, and recent balls may not be available from this endpoint. No invented live data is shown.

## Test

```sh
node --test backend/*.test.mjs
flutter test test/cricket_http_repository_test.dart
```

The Flutter integration workflow installs Flutter stable and runs focused repository and theme tests. GitHub Actions uses the repository secret `API_CRIC_CRED` to test the real API on pushes that change the backend or its validation workflow, and on manual runs. No raw payload or secret is printed. The secret is not automatically available on your laptop.

## Future production deployment

The Node.js proxy is for loopback development. A hosted HTTPS backend should add configured origins, abuse protection, and shared caching. The existing Firestore repository is retained for a future Firebase sync implementation. For public/commercial deployment, first check your CricketData plan's data usage terms. Do not expose a provider API key in the client, public repository, or a published build.
