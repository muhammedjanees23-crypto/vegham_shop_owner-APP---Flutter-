"""macOS/Linux alternative: run python3 tool/setup.py in the source directory."""
import pathlib
import re
import shutil
import subprocess
import tempfile
import plistlib

root = pathlib.Path(__file__).resolve().parent.parent
if not shutil.which("flutter"):
    raise SystemExit("Flutter is not on PATH.")
with tempfile.TemporaryDirectory(prefix="vegham_") as directory:
    target = pathlib.Path(directory) / "vegham_shop_owner"
    subprocess.run([
        "flutter", "create", "--no-pub", "--platforms=android,ios",
        "--org", "com.vegham", "--project-name", "vegham_shop_owner",
        "--android-language", "kotlin", "--ios-language", "swift", str(target),
    ], check=True)
    for item in ("android", "ios", ".metadata"):
        source, destination = target / item, root / item
        if not destination.exists():
            if source.is_dir():
                shutil.copytree(source, destination)
            else:
                shutil.copy2(source, destination)

manifest = root / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text()
for permission in ("android.permission.INTERNET", "android.permission.ACCESS_FINE_LOCATION", "android.permission.ACCESS_COARSE_LOCATION"):
    if permission not in text:
        text = text.replace("<application", f'<uses-permission android:name="{permission}" />\n    <application', 1)
text = re.sub(r'android:label="[^"]*"', 'android:label="Vegham Shop Owner"', text)
manifest.write_text(text)
for gradle in (root / "android/app/build.gradle.kts", root / "android/app/build.gradle"):
    if gradle.exists():
        text = gradle.read_text()
        text = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", text)
        text = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 24", text)
        gradle.write_text(text)

info = root / "ios/Runner/Info.plist"
with info.open("rb") as stream:
    data = plistlib.load(stream)
data["CFBundleDisplayName"] = "Vegham Shop Owner"
data["NSCameraUsageDescription"] = "Take photos of your shop and products."
data["NSPhotoLibraryUsageDescription"] = "Choose photos of your shop and products."
data["NSLocationWhenInUseUsageDescription"] = "Capture the GPS location of your shop during registration."
with info.open("wb") as stream:
    plistlib.dump(data, stream, sort_keys=False)

subprocess.run(["flutter", "pub", "get"], cwd=root, check=True)
print("Setup complete. Configure your public Supabase key and follow README.md.")
