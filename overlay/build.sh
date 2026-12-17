#!/bin/bash
# Build UsbNoPrompt.apk (run on Linux / WSL, from this folder).
#
# Needs:  sudo apt install -y aapt apksigner default-jdk-headless
# Needs:  framework-res.apk pulled from YOUR tablet, so the overlay is
#         built against the exact Android build it will run on:
#             adb pull /system/framework/framework-res.apk
#
# Usage:  ./build.sh /path/to/framework-res.apk
set -e
FW="${1:?usage: ./build.sh /path/to/framework-res.apk}"

aapt package -f -M AndroidManifest.xml -S res -I "$FW" -F unsigned.apk

# Any self-signed key works; it only has to be signed, not trusted.
if [ ! -f key.jks ]; then
  keytool -genkeypair -keystore key.jks -alias k -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass android -keypass android -dname "CN=overlay"
fi
apksigner sign --ks key.jks --ks-pass pass:android --out UsbNoPrompt.apk unsigned.apk
echo "Built UsbNoPrompt.apk"
