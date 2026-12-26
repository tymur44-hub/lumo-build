set -eu
mkdir -p App/Assets.xcassets/AppIcon.appiconset Data
cd App/Assets.xcassets
echo '{"info":{"author":"xcode","version":1}}' > Contents.json
cd AppIcon.appiconset
sips -s format png ../../logo.jpg --out icon.png
echo '{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' > Contents.json
cd ../../..
xcodegen generate
