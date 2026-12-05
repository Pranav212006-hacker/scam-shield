"""Adds Scam Shield's live protection, share and text-selection entries to the
AndroidManifest.xml that `flutter create` generates. Run by the GitHub build."""
import sys

path = sys.argv[1]
s = open(path, encoding="utf-8").read()

def once(old, new, text):
    assert old in text, f"could not find {old!r} in manifest"
    return text.replace(old, new, 1)

# App name shown under the icon
s = s.replace('android:label="scam_shield"', 'android:label="Scam Shield"', 1)

# Permission to show alerts (Android 13+ asks the user). Also make sure the
# release app can never get internet access, even if a library asks for it.
if "xmlns:tools" not in s:
    s = once('xmlns:android="http://schemas.android.com/apk/res/android"',
             'xmlns:android="http://schemas.android.com/apk/res/android"\n    xmlns:tools="http://schemas.android.com/tools"', s)
s = once("<application",
         '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n'
         '    <uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>\n'
         '    <application', s)

# "Share to Scam Shield" and "select text -> Scam Shield"
share = """            <intent-filter>
                <action android:name="android.intent.action.SEND"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <data android:mimeType="text/plain"/>
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.PROCESS_TEXT"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <data android:mimeType="text/plain"/>
            </intent-filter>
        </activity>"""
s = once("</activity>", share, s)

# Live protection service (only runs after the user grants Notification access),
# call screening service (only after the user picks Scam Shield as caller ID & spam app)
# and the receiver behind the "Block" button on call warnings.
service = """        <service
            android:name=".ScamListenerService"
            android:label="Scam Shield live protection"
            android:exported="false"
            android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE">
            <intent-filter>
                <action android:name="android.service.notification.NotificationListenerService"/>
            </intent-filter>
        </service>
        <service
            android:name=".CallScreener"
            android:exported="true"
            android:permission="android.permission.BIND_SCREENING_SERVICE">
            <intent-filter>
                <action android:name="android.telecom.CallScreeningService"/>
            </intent-filter>
        </service>
        <receiver android:name=".BlockReceiver" android:exported="false"/>
    </application>"""
s = once("</application>", service, s)

open(path, "w", encoding="utf-8").write(s)
print("AndroidManifest.xml patched for Scam Shield")
