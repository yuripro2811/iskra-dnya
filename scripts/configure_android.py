import os
import re

manifest_path = "android/app/src/main/AndroidManifest.xml"
if os.path.exists(manifest_path):
    with open(manifest_path, "r", encoding="utf-8") as f:
        manifest = f.read()

    permissions = [
        '<uses-permission android:name="android.permission.INTERNET"/>',
        '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
        '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
        '<uses-permission android:name="android.permission.VIBRATE"/>',
    ]
    perm_block = "\n    ".join(p for p in permissions if p not in manifest)
    if perm_block:
        manifest = manifest.replace("<application", f"{perm_block}\n    <application", 1)

    receivers = '''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>
    '''
    if "ScheduledNotificationReceiver" not in manifest:
        manifest = manifest.replace("</application>", f"{receivers}\n    </application>", 1)

    with open(manifest_path, "w", encoding="utf-8") as f:
        f.write(manifest)
    print("Updated AndroidManifest.xml successfully.")

gradle_kts = "android/app/build.gradle.kts"
gradle_groovy = "android/app/build.gradle"

if os.path.exists(gradle_kts):
    with open(gradle_kts, "r", encoding="utf-8") as f:
        content = f.read()

    if "isCoreLibraryDesugaringEnabled" not in content:
        content = content.replace(
            "compileOptions {",
            "compileOptions {\n        isCoreLibraryDesugaringEnabled = true",
            1,
        )
    content = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 21", content)
    if "desugar_jdk_libs" not in content:
        if "dependencies {" in content:
            content = content.replace(
                "dependencies {",
                'dependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
                1,
            )
        else:
            content += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'

    with open(gradle_kts, "w", encoding="utf-8") as f:
        f.write(content)
    print("Updated build.gradle.kts successfully.")

elif os.path.exists(gradle_groovy):
    with open(gradle_groovy, "r", encoding="utf-8") as f:
        content = f.read()

    if "coreLibraryDesugaringEnabled" not in content:
        content = content.replace(
            "compileOptions {",
            "compileOptions {\n        coreLibraryDesugaringEnabled true",
            1,
        )
    content = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 21", content)
    if "desugar_jdk_libs" not in content:
        if "dependencies {" in content:
            content = content.replace(
                "dependencies {",
                'dependencies {\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"',
                1,
            )
        else:
            content += '\ndependencies {\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"\n}\n'

    with open(gradle_groovy, "w", encoding="utf-8") as f:
        f.write(content)
    print("Updated build.gradle successfully.")
