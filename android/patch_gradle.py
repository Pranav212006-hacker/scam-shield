"""Makes the release APK use your own signing key (android/app/upload.jks), so new
versions install over old ones. Run by the GitHub build only when the key exists."""
import os
import sys

app_dir = sys.argv[1]  # app/android/app
kts = os.path.join(app_dir, "build.gradle.kts")
groovy = os.path.join(app_dir, "build.gradle")

if os.path.exists(kts):
    path = kts
    s = open(path, encoding="utf-8").read()
    block = """    signingConfigs {
        create("release") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("SIGNING_PASSWORD")
            keyAlias = "scamshield"
            keyPassword = System.getenv("SIGNING_PASSWORD")
        }
    }

    buildTypes {"""
    old_cfg, new_cfg = 'signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")'
else:
    path = groovy
    s = open(path, encoding="utf-8").read()
    block = """    signingConfigs {
        release {
            storeFile file("upload.jks")
            storePassword System.getenv("SIGNING_PASSWORD")
            keyAlias "scamshield"
            keyPassword System.getenv("SIGNING_PASSWORD")
        }
    }

    buildTypes {"""
    old_cfg, new_cfg = "signingConfig signingConfigs.debug", "signingConfig signingConfigs.release"

assert "    buildTypes {" in s, "buildTypes block not found"
assert old_cfg in s, "release signingConfig line not found"
s = s.replace("    buildTypes {", block, 1).replace(old_cfg, new_cfg, 1)
open(path, "w", encoding="utf-8").write(s)
print("Release build will be signed with upload.jks")
