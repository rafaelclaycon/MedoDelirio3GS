#!/bin/bash
#
# Builds MedoDelirio3GS.ipa on a modern Mac, without Snow Leopard or Xcode 4.2.
# Made for the iPhone 5 with iOS 6.1.4 that runs in Light Touch.
#
#   scripts/build_ipa.sh [output.ipa]        (default: build/MedoDelirio3GS.ipa)
#
# It needs a current Xcode, Rosetta, and two old Xcode disk images from Apple:
#
#   Xcode_7.3.1.dmg                    has a compiler for the iPhone 5 that still runs here
#   xcode_4.2_for_snow_leopard.dmg     has the iOS 5.0 SDK, to build against the real thing
#
# They are looked for in ~/Downloads. Use XCODE7_DMG and XCODE4_DMG to point somewhere else.
# The first run copies the compiler and the SDK to ~/Library/Caches (about 360 MB). After that the
# disk images aren't needed, and a build takes a few seconds.
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP=MedoDelirio3GS
SRC="$ROOT/$APP"
OUT="${1:-$ROOT/build/$APP.ipa}"
XCODE7_DMG="${XCODE7_DMG:-$HOME/Downloads/Xcode_7.3.1.dmg}"
XCODE4_DMG="${XCODE4_DMG:-$HOME/Downloads/xcode_4.2_for_snow_leopard.dmg}"
CACHE="${MD3_CACHE:-$HOME/Library/Caches/$APP}"
SDK="$CACHE/iPhoneOS5.0.sdk"
TOOLS="$CACHE/Xcode7.3.1-toolchain"

WORK="$(mktemp -d)"
mkdir "$WORK/xcode7" "$WORK/xcode4" "$WORK/obj"

cleanup() {
    local volume
    for volume in "$WORK/xcode7" "$WORK/xcode4"; do
        if mount | grep -q " on .*${volume#/} "; then hdiutil detach -quiet "$volume" || true; fi
    done
    # Never delete through a disk image that is still mounted.
    if ! mount | grep -q "${WORK#/}"; then rm -rf "$WORK"; fi
}
trap cleanup EXIT

step() { echo "==> $*"; }
open_dmg() {
    [ -f "$1" ] || { echo "Can't find $1" >&2; exit 1; }
    hdiutil attach -quiet -readonly -nobrowse -noverify -mountpoint "$2" "$1" 2>/dev/null
}

if [ ! -d "$SDK" ]; then
    step "Copying the iOS 5.0 SDK out of Xcode 4.2 (first run only)"
    open_dmg "$XCODE4_DMG" "$WORK/xcode4"
    mkdir -p "$CACHE" "$WORK/sdk/root"
    (cd "$WORK/sdk" && xar -xf "$WORK/xcode4/Packages/iPhoneSDK5_0.pkg" Payload \
        && cd root && gunzip -c ../Payload | cpio -idm --quiet)
    mv "$WORK/sdk/root/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS5.0.sdk" "$SDK"
fi

if [ ! -d "$TOOLS" ]; then
    step "Copying the compiler out of Xcode 7.3.1 (first run only)"
    open_dmg "$XCODE7_DMG" "$WORK/xcode7"
    FROM="$WORK/xcode7/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr"
    mkdir -p "$CACHE" "$WORK/tools/bin" "$WORK/tools/lib"
    cp "$FROM/bin/clang" "$FROM/bin/ld" "$WORK/tools/bin/"
    cp "$FROM/lib/libLTO.dylib" "$WORK/tools/lib/"
    cp -R "$FROM/lib/clang" "$WORK/tools/lib/"
    mv "$WORK/tools" "$TOOLS"
fi

step "Compiling with Xcode 7.3.1's clang"
CC=(arch -x86_64 "$TOOLS/bin/clang" -B "$TOOLS/bin"
    -arch armv7 -isysroot "$SDK" -miphoneos-version-min=5.0)
for file in "$SRC"/*.m; do
    "${CC[@]}" -fobjc-arc -Os -Wall -DNS_BLOCK_ASSERTIONS=1 -include "$SRC/$APP-Prefix.pch" \
        -c "$file" -o "$WORK/obj/$(basename "$file" .m).o"
done

BUNDLE="$WORK/Payload/$APP.app"
mkdir -p "$BUNDLE/en.lproj"
# No -fobjc-arc here: it would add a helper for iOS 4 that doesn't link with this SDK.
"${CC[@]}" -dead_strip "$WORK"/obj/*.o -framework UIKit -framework Foundation -framework CoreGraphics \
    -framework AVFoundation -framework AudioToolbox -framework CoreMedia -framework ImageIO \
    -framework MediaPlayer -lobjc -o "$BUNDLE/$APP"

step "Compiling the storyboard"
# Today's ibtool stops at iOS 7, so its result is rewritten the way Xcode did it in 2012.
xcrun ibtool --errors --warnings --output-format human-readable-text --minimum-deployment-target 7.0 \
    --target-device iphone --compile "$WORK/new.storyboardc" "$SRC/MainStoryboard.storyboard"
python3 "$ROOT/scripts/convert_storyboard.py" "$SRC/MainStoryboard.storyboard" "$WORK/new.storyboardc" \
    "$BUNDLE/MainStoryboard.storyboardc"

step "Putting the app together"
cp "$SRC"/*.png "$BUNDLE/"
plutil -convert binary1 -o "$BUNDLE/en.lproj/InfoPlist.strings" "$SRC/en.lproj/InfoPlist.strings"
printf 'APPL????' > "$BUNDLE/PkgInfo"
python3 - "$SRC/$APP-Info.plist" "$BUNDLE" "$APP" <<'PYTHON'
import plistlib, re, struct, sys, zlib
source, bundle, name = sys.argv[1:]

def fill(value):
    if isinstance(value, str):
        return re.sub(r'\$\{(EXECUTABLE_NAME|PRODUCT_NAME)(:rfc1034identifier)?\}', name, value)
    return value

info = {key: fill(value) for key, value in plistlib.load(open(source, 'rb')).items()}
info.update(MinimumOSVersion='5.0', UIDeviceFamily=[1], CFBundleSupportedPlatforms=['iPhoneOS'],
            DTPlatformName='iphoneos', DTPlatformVersion='5.0', DTSDKName='iphoneos5.0')
plistlib.dump(info, open(bundle + '/Info.plist', 'wb'), fmt=plistlib.FMT_BINARY)

# A plain black launch image. Its name is what tells iOS 6 to use the iPhone 5's whole screen.
def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))
with open(bundle + '/Default-568h@2x.png', 'wb') as image:
    image.write(b'\x89PNG\r\n\x1a\n'
                + chunk(b'IHDR', struct.pack('>IIBBBBB', 640, 1136, 8, 2, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress((b'\0' + b'\0' * 640 * 3) * 1136, 9))
                + chunk(b'IEND', b''))
PYTHON

step "Signing and zipping"
# Ad hoc, so no certificate is needed. iOS 6 only reads the SHA-1 half of the signature.
codesign -f -s - --digest-algorithm=sha1,sha256 "$BUNDLE" 2>&1 | grep -vE 'SHA1 will be deprecated' || true
codesign --verify --strict "$BUNDLE"
(cd "$WORK" && zip -qryX new.ipa Payload)
mkdir -p "$(dirname "$OUT")"
mv -f "$WORK/new.ipa" "$OUT"
step "Done: $OUT"
