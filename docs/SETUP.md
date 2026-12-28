# Local setup (Linux Mint)

This gets a Linux Mint desktop ready to build the app and debug it on an
Android phone **over Wi-Fi only** (no USB cable needed at any point).

## Do I need Kotlin?

No. The app is written in Dart with Flutter, and the same Dart code will build
the iOS app later. Kotlin only shows up in two places:

- `android/app/build.gradle.kts` (Gradle build config, written in Kotlin syntax)
- `MainActivity.kt` (a 5-line generated file)

You only write Kotlin if a feature needs a native Android API that no Flutter
plugin covers (rare). The Android SDK and a JDK are still required, because
Flutter uses them to build the APK.

## 1. Check what you already have

```bash
flutter --version
flutter doctor -v
```

You want green checks for **Flutter** and **Android toolchain**. Linux desktop
and Chrome can stay red; they are not needed. Fix whatever is red under
"Android toolchain" with the steps below, then run `flutter doctor` again.

## 2. Flutter SDK (skip if `flutter --version` already works)

```bash
sudo apt update
sudo apt install -y curl git unzip xz-utils zip libglu1-mesa make
mkdir -p ~/development && cd ~/development
# Get the current stable tarball link from https://docs.flutter.dev/install/archive
tar -xf ~/Downloads/flutter_linux_*-stable.tar.xz
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
flutter --version
```

The repo's CI pins Flutter **3.50.3**. Run `flutter upgrade` if you are on an
older version.

## 3. Android SDK + JDK (via Android Studio)

Android Studio is the easiest way to get the SDK, build tools and a JDK 17.
You do not have to use it as your editor.

1. Download the Linux `.tar.gz` from https://developer.android.com/studio
   (Mint disables Snap by default, so use the tarball).
2. Unpack and start it:
   ```bash
   sudo tar -xzf ~/Downloads/android-studio-*-linux.tar.gz -C /opt
   /opt/android-studio/bin/studio.sh
   ```
3. Follow the setup wizard (Standard install). It installs the SDK to
   `~/Android/Sdk`.
4. In **Settings > Languages & Frameworks > Android SDK > SDK Tools**, tick
   **Android SDK Command-line Tools (latest)** and apply.
5. Optional: install the **Flutter** plugin (Settings > Plugins).

Add the SDK to your shell:

```bash
cat >> ~/.bashrc <<'EOF'
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
EOF
source ~/.bashrc
flutter doctor --android-licenses   # accept all
flutter doctor
```

Editor: VS Code with the **Flutter** extension works well. The repo includes
`.vscode/launch.json` with "CastCasket (dev)" and "CastCasket (prod)".

## 4. Wireless debugging (no USB)

Needs Android 11 or newer, and the phone and PC on the same Wi-Fi network.

**On the phone, once:**

1. Settings > About phone > tap **Build number** 7 times to unlock
   Developer options.
2. Settings > System > Developer options > turn on **Wireless debugging**.
   Accept "Allow on this network".

**Pair, once per phone/PC:**

```bash
./tool/adb-wireless.sh pair
```

On the phone, tap **Wireless debugging > Pair device with pairing code** and
type the IP:port and six-digit code it shows into the script.

**Connect, every session:**

```bash
./tool/adb-wireless.sh          # finds the phone automatically via mDNS
# or, if that fails, use the IP:port on the main Wireless debugging screen:
./tool/adb-wireless.sh 192.168.1.50:41235
flutter devices                 # your phone should be listed
```

Note: the **connect** port is different from the **pairing** port, and it
changes each time Wireless debugging is toggled.

**Troubleshooting**

- *Phone not found by mDNS*: Mint's firewall (`ufw`) may block it. Either pass
  the IP:port by hand or allow mDNS: `sudo ufw allow 5353/udp`.
- *Connection drops when the screen locks*: in Developer options, turn on
  **Stay awake** (works while charging) and turn off any battery optimisation
  for Wireless debugging.
- *"failed to connect"*: toggle Wireless debugging off and on, then reconnect
  with the new port.
- *Guest / isolated Wi-Fi*: client isolation blocks adb. Use your home network
  or a phone hotspot with the PC joined to it.

## 5. Run the app

```bash
git clone git@github.com:<owner>/<repo>.git && cd <repo>
make get
make check     # same checks CI runs
make run       # installs "CastCasket Dev" on the phone with hot reload
```

`make run FLAVOR=prod` builds the production variant. Dev and prod install side
by side (`com.castcasket.app.dev` vs `com.castcasket.app`).

Hot reload works over Wi-Fi exactly as over USB: press `r` in the terminal (or
save in VS Code).

## Google sign-in

"Continue with Google" opens Android's account picker, gets an ID token for
the website's server, and sends it to `/api/auth/sign-in/social`. All OAuth
clients live in one Google Cloud project, under
[Credentials](https://console.cloud.google.com/apis/credentials):

| Client | Type | Where it is used |
|---|---|---|
| Website | Web | `GOOGLE_SERVER_CLIENT_ID` in `apps/castcasket/config/*.json` and the website's `GOOGLE_CLIENT_ID`; the two must match |
| `com.castcasket.app` | Android | Nowhere in code; it only has to exist |
| `com.castcasket.app.dev` | Android | Nowhere in code; it only has to exist |

Both Android clients use the SHA-1 of the key the app is signed with. For the
current shared test key:

```bash
keytool -list -v -keystore apps/castcasket/android/app/test-signing.keystore \
  -storepass android | grep SHA1
```

**When the signing key changes** (before the Play Store), add Android clients
with the new SHA-1, and Google Play's own app signing SHA-1, or sign-in stops
working. If the picker opens and then fails, a wrong package name or SHA-1 is
the usual reason; dev builds show Google's error text on the login screen.
