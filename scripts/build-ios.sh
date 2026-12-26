#!/bin/bash
set -euo pipefail
role="${1:?customer or courier}"
case "$role" in
 customer) product=Velo; display=Velo; bundle=app.velo.food.ios; icon=AppIconCustomer; path=index.html; file=Velo-5.0-unsigned.ipa ;;
 courier) product=VeloCourier; display="Velo Курьер"; bundle=app.velo.courier.ios; icon=AppIconCourier; path=courier.html; file=Velo-Courier-5.0-unsigned.ipa ;;
 *) exit 2 ;;
esac
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
build="$root/build/$role"
mkdir -p "$build/products" "$build/package/Payload" "$root/artifacts"
xcodebuild -project VeloApp.xcodeproj -target VeloApp -configuration Release -sdk iphoneos \
  "CONFIGURATION_BUILD_DIR=$build/products" "OBJROOT=$build/obj" "SYMROOT=$build/sym" \
  "PRODUCT_NAME=$product" "PRODUCT_BUNDLE_IDENTIFIER=$bundle" "VELO_DISPLAY_NAME=$display" \
  "VELO_START_URL=https://velo-food-moscow-472.quietpage16.chatgpt.site/velo/$path" \
  "ASSETCATALOG_COMPILER_APPICON_NAME=$icon" "CODE_SIGNING_ALLOWED=NO" "CODE_SIGNING_REQUIRED=NO" \
  "CODE_SIGN_IDENTITY=" "ARCHS=arm64" "ONLY_ACTIVE_ARCH=NO" build
app="$build/products/$product.app"
test -d "$app"
test -f "$app/$product"
test -f "$app/location-bridge.js"
plutil -lint "$app/Info.plist"
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")" = "$bundle"
test "$(/usr/libexec/PlistBuddy -c 'Print VeloStartURL' "$app/Info.plist")" = "https://velo-food-moscow-472.quietpage16.chatgpt.site/velo/$path"
file "$app/$product" | grep 'arm64'
ditto "$app" "$build/package/Payload/$product.app"
cd "$build/package"
ditto -c -k --keepParent Payload "$root/artifacts/$file"
unzip -t "$root/artifacts/$file"
echo "$file"
