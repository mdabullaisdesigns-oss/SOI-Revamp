"""Reads android/app/google-services.json (written in CI from the GOOGLE_SERVICES_JSON secret, never committed) and
writes firebase_defines.json for `flutter build --dart-define-from-file`, so the app can start Firebase sign-in.

It also prints, without any keys, what Firebase knows about the app: which Android package names are registered,
which signing-key fingerprints (SHA-1) are on each, and whether the Google sign-in web client exists. Google
sign-in needs the SHA-1 of the key that signed the APK to be on the package's entry in Firebase.

usage: python3 tool/firebase_defines.py [package name to prefer]
"""
import json
import os
import sys

here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = os.path.join(here, "android", "app", "google-services.json")
out = os.path.join(here, "firebase_defines.json")
summary = os.environ.get("GITHUB_STEP_SUMMARY")
prefer = sys.argv[1:] or ["in.co.spiritofislam.app.flutter", "in.co.spiritofislam.app"]


def say(line=""):
    print(line)
    if summary:
        with open(summary, "a") as f:
            f.write(line + "\n")


if not os.path.exists(src):
    say("Firebase: no google-services.json, so this build has no sign-in.")
    sys.exit(0)

gs = json.load(open(src))
info = gs.get("project_info", {})
clients = gs.get("client", [])
by_pkg = {c.get("client_info", {}).get("android_client_info", {}).get("package_name"): c for c in clients}

say("### Firebase sign-in")
say(f"Project: {info.get('project_id')}")
for pkg, c in by_pkg.items():
    shas = [o.get("android_info", {}).get("certificate_hash", "") for o in c.get("oauth_client", []) if o.get("client_type") == 1]
    shas = [":".join(h[i:i + 2] for i in range(0, len(h), 2)).upper() for h in shas if h]
    say(f"- Android app `{pkg}`: SHA-1 on file: {', '.join(shas) if shas else 'none'}")

pick = next((p for p in prefer if p in by_pkg), None) or (next(iter(by_pkg)) if by_pkg else None)
if pick is None:
    say("No Android app in google-services.json - no sign-in in this build.")
    sys.exit(0)
c = by_pkg[pick]
web = ""
for o in c.get("oauth_client", []) + [x for s in c.get("services", {}).values() if isinstance(s, dict) for x in s.get("other_platform_oauth_client", [])]:
    if o.get("client_type") == 3:
        web = o.get("client_id", "")
        break
key = (c.get("api_key") or [{}])[0].get("current_key", "")
defines = {
    "FB_API_KEY": key,
    "FB_APP_ID": c.get("client_info", {}).get("mobilesdk_app_id", ""),
    "FB_SENDER_ID": info.get("project_number", ""),
    "FB_PROJECT_ID": info.get("project_id", ""),
    "FB_STORAGE": info.get("storage_bucket", ""),
    "FB_WEB_CLIENT": web,
}
json.dump(defines, open(out, "w"))
say(f"The app signs in as the Firebase Android app `{pick}`. Google sign-in web client: {'found' if web else 'MISSING (turn on Google in Firebase Authentication, then download google-services.json again)'}.")
