#!/bin/bash
# 构建 LiveContainer + SideStore 完整包（含 AutoPiP 补丁）
set -euo pipefail
export scheme=LiveContainer
export archive_path=archive
cd "$(dirname "$0")/.."

echo "==== Xcode ===="
xcodebuild -version

echo "==== 依赖 ===="
sh .github/prepare_dependencies.sh

echo "==== AppIcon (mac52 星际浣熊) ===="
# 图标 PNG 以 base64 文本进仓(推送通道只走文本),构建时解码覆盖三张图标位
ICONSET="Resources/Assets.xcassets/AppIcon.appiconset"
if [ -f Resources/AppIconRaccoon1024.png.b64 ]; then
  base64 -D -i Resources/AppIconRaccoon1024.png.b64 -o "$ICONSET/AppIcon1024.png" 2>/dev/null || base64 -d Resources/AppIconRaccoon1024.png.b64 > "$ICONSET/AppIcon1024.png"
  cp "$ICONSET/AppIcon1024.png" "$ICONSET/AppIconDark1024.png"
  cp "$ICONSET/AppIcon1024.png" "$ICONSET/AppIconDark1024 1.png"
  echo "icon replaced: $(wc -c < "$ICONSET/AppIcon1024.png") bytes"
fi

echo "==== Archive ===="
set +e
xcodebuild archive \
  -archivePath "$archive_path" \
  -scheme "$scheme" \
  -project LiveContainer.xcodeproj \
  -sdk iphoneos -arch arm64 -configuration Release \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO 2>&1 | tee /tmp/xcodebuild.log
xcode_code=${PIPESTATUS[0]}
set -e
if [ "$xcode_code" != "0" ]; then
  grep -E "error:" /tmp/xcodebuild.log | head -30 | while IFS= read -r l; do echo "::error::$l"; done
  exit $xcode_code
fi

echo "==== 组装 Payload ===="
rm -rf Payload out && mkdir out
mv "$archive_path.xcarchive/Products/Applications" out/Payload
cd out

echo "==== SideStore dylibify 工具 ===="
wget -q https://github.com/LiveContainer/dylibify/releases/download/1.0/dylibify -O ../dylibify
chmod +x ../dylibify
cd ..
pwd

PAYLOAD=out/Payload
APP="$PAYLOAD/LiveContainer.app"
echo "check app: $APP" 
ls -d "$APP"

# 1. 去掉 SideStoreSupport 后先打普通版
mkdir -p tmp
mv "$APP/Frameworks/SideStoreSupport.framework" tmp/
(cd out && zip -r -y ../"$scheme.ipa" Payload -x "._*" -x ".DS_Store" -x "__MACOSX")
mv tmp/SideStoreSupport.framework "$APP/Frameworks/"

# 2. Info.plist 与设置项
PB=/usr/libexec/PlistBuddy
$PB -c 'Add :ALTAppGroups array' "$APP/Info.plist"
$PB -c 'Add :ALTAppGroups: string group.com.SideStore.SideStore' "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:1 dict" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:1:CFBundleURLName string com.kdt.livecontainer.sidestoreurlscheme" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:1:CFBundleURLSchemes array" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:1:CFBundleURLSchemes:0 string sidestore" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:2 dict" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:2:CFBundleURLName string com.kdt.livecontainer.sidestorebackupurlscheme" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:2:CFBundleURLSchemes array" "$APP/Info.plist"
$PB -c "Add :CFBundleURLTypes:2:CFBundleURLSchemes:0 string sidestore-com.kdt.livecontainer" "$APP/Info.plist"
$PB -c "Add :INIntentsSupported array" "$APP/Info.plist"
$PB -c "Add :INIntentsSupported:0 string RefreshAllIntent" "$APP/Info.plist"
$PB -c "Add :INIntentsSupported:1 string ViewAppIntent" "$APP/Info.plist"
$PB -c "Add :NSUserActivityTypes array" "$APP/Info.plist"
$PB -c "Add :NSUserActivityTypes:0 string RefreshAllIntent" "$APP/Info.plist"
$PB -c "Add :NSUserActivityTypes:1 string ViewAppIntent" "$APP/Info.plist"
$PB -c "Add :PreferenceSpecifiers:3:Type string PSToggleSwitchSpecifier" "$APP/Settings.bundle/Root.plist"
$PB -c "Add :PreferenceSpecifiers:3:Title string Open SideStore" "$APP/Settings.bundle/Root.plist"
$PB -c "Add :PreferenceSpecifiers:3:Key string LCOpenSideStore" "$APP/Settings.bundle/Root.plist"
$PB -c "Add :PreferenceSpecifiers:3:DefaultValue bool false" "$APP/Settings.bundle/Root.plist"

# 3. 下载 SideStore 并 dylibify
echo "==== SideStore ===="
cd tmp
wget -q https://github.com/LiveContainer/SideStore/releases/download/nightly/SideStore.ipa -O SideStore.ipa
unzip -q -o SideStore.ipa
cd ..
mv tmp/Payload/SideStore.app "$APP/Frameworks/SideStoreApp.framework"
./dylibify "$APP/Frameworks/SideStoreApp.framework/SideStore" "$APP/Frameworks/SideStoreApp.framework/SideStore.dylib"
rm "$APP/Frameworks/SideStoreApp.framework/SideStore"
mv "$APP/Frameworks/SideStoreApp.framework/SideStore.dylib" "$APP/Frameworks/SideStoreApp.framework/SideStore"
# dylibify 改过文件，用 macOS codesign 覆盖旧签名
codesign -f -s - "$APP/Frameworks/SideStoreApp.framework/SideStore"
cp .github/sidelc/LCAppInfo.plist "$APP/Frameworks/SideStoreApp.framework/"

# 4. Intents
cp "$APP/Frameworks/SideStoreApp.framework/Intents.intentdefinition" "$APP/"
cp "$APP/Frameworks/SideStoreApp.framework/ViewApp.intentdefinition" "$APP/"
rm -rf "$APP/Metadata.appintents"
cp -r "$APP/Frameworks/SideStoreApp.framework/Metadata.appintents" "$APP/Metadata.appintents"
sed -i '' 's/9SideStore20RefreshAllAppsIntentV/16SideStoreSupport20RefreshAllAppsIntentV/g' "$APP/Metadata.appintents/extract.actionsdata"
sed -i '' 's/9SideStore26RefreshAllAppsWidgetIntentV/16SideStoreSupport26RefreshAllAppsWidgetIntentV/g' "$APP/Metadata.appintents/extract.actionsdata"

# 5. Widget
mv "$APP/Frameworks/SideStoreApp.framework/PlugIns/AltWidgetExtension.appex" "$APP/PlugIns/LiveWidgetExtension.appex"
$PB -c "Set :CFBundleIdentifier com.kdt.livecontainer.LiveWidget" "$APP/PlugIns/LiveWidgetExtension.appex/Info.plist"
$PB -c "Set :CFBundleExecutable LiveWidgetExtension" "$APP/PlugIns/LiveWidgetExtension.appex/Info.plist"
mv "$APP/PlugIns/LiveWidgetExtension.appex/AltWidgetExtension" "$APP/PlugIns/LiveWidgetExtension.appex/LiveWidgetExtension"
rm -rf .zsign_cache
# 清掉整个包里的旧签名，避免残留 _CodeSignature 与文件哈希不匹配
find "$PAYLOAD" -type d -name "_CodeSignature" -prune -exec rm -rf {} + || true
codesign -f -s - --entitlements .github/sidelc/LiveWidgetExtension_adhoc.xml "$APP/PlugIns/LiveWidgetExtension.appex/LiveWidgetExtension"

# 6. 打包
echo "==== 打包 ===="
(cd out && zip -r -y ../"$scheme+SideStore.ipa" Payload -x "._*" -x ".DS_Store" -x "__MACOSX")
ls -l "$scheme.ipa" "$scheme+SideStore.ipa"
