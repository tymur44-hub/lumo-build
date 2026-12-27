#!/bin/bash
set -euo pipefail
role="${1:?customer or courier}"
case "$role" in
 customer) product=Velo; display=Velo; bundle=app.velo.food.ios; icon=AppIconCustomer; scheme=velo-client; stem=Velo-Native; info=VeloApp/Info.plist ;;
 courier) product=VeloCourier; display="Velo Курьер"; bundle=app.velo.courier.ios; icon=AppIconCourier; scheme=velo-courier; stem=Velo-Courier-Native; info=VeloApp/Info-Courier.plist ;;
 restaurant) product=VeloRestaurant; display="Velo Ресторан"; bundle=app.velo.restaurant.ios; icon=AppIconCustomer; scheme=velo-restaurant; stem=Velo-Restaurant-Native; info=VeloApp/Info.plist ;;
 *) exit 2 ;;
esac
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
build="$root/build/$role"
mkdir -p "$build/products" "$build/package/Payload" "$root/artifacts"
xcodebuild -project VeloApp.xcodeproj -target VeloApp -configuration Release -sdk iphoneos \
  "CONFIGURATION_BUILD_DIR=$build/products" "OBJROOT=$build/obj" "SYMROOT=$build/sym" \
  "PRODUCT_NAME=$product" "PRODUCT_BUNDLE_IDENTIFIER=$bundle" "VELO_DISPLAY_NAME=$display" \
  "VELO_MAPS_URL=${VELO_MAPS_URL:-}" "VELO_ROLE=$role" "VELO_SCHEME=$scheme" "INFOPLIST_FILE=$info" \
  "ASSETCATALOG_COMPILER_APPICON_NAME=$icon" "CODE_SIGNING_ALLOWED=NO" "CODE_SIGNING_REQUIRED=NO" \
  "CODE_SIGN_IDENTITY=" "ARCHS=arm64" "ONLY_ACTIVE_ARCH=NO" build
app="$build/products/$product.app"
test -d "$app"
test -f "$app/$product"
test -f "$app/catalog.json"
test ! -f "$app/location-bridge.js"
plutil -lint "$app/Info.plist"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Info.plist")"
file="$stem-$version-unsigned.ipa"
if [[ "$role" == courier ]]; then
  test "$(/usr/libexec/PlistBuddy -c 'Print UIBackgroundModes:0' "$app/Info.plist")" = location
else
  ! /usr/libexec/PlistBuddy -c 'Print UIBackgroundModes' "$app/Info.plist" >/dev/null 2>&1
fi
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")" = "$bundle"
test "$(/usr/libexec/PlistBuddy -c 'Print VeloRole' "$app/Info.plist")" = "$role"
if [[ -n "${VELO_MAPS_URL:-}" ]]; then
  test "$(/usr/libexec/PlistBuddy -c 'Print VeloMapsURL' "$app/Info.plist")" = "$VELO_MAPS_URL"
fi
file "$app/$product" | grep 'arm64'
ditto "$app" "$build/package/Payload/$product.app"
cd "$build/package"
ditto -c -k --keepParent Payload "$root/artifacts/$file"
unzip -t "$root/artifacts/$file"
echo "$file"

