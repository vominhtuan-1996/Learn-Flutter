#!/bin/bash
# xoá cache rồi update shorebird khi lỗi 
# rm -rf ~/.shorebird/bin/cache
# shorebird upgrade
echo "==========================="
echo "  Shorebird Build Script"
echo "==========================="

choice=$(gum choose "Release" "Patch" "Preview" "Exit")

case $choice in
  "Release")
    echo "👉 Running Shorebird Release..."
    flutter clean
    source shore_bird_ci_cd/shorebird.env 
    
    FLUTTER_VERSION=$(sed -nE 's/.*"flutter": *"([^"]+)".*/\1/p' .fvmrc)
    [ -n "$FLUTTER_VERSION" ] || { echo "❌ Không đọc được .fvmrc"; exit 1; }
    yes | shorebird release ios --flutter-version="$FLUTTER_VERSION" --no-codesign
    cd learnflutter/ios || exit
    fastlane shorebird_release
    ;;
  "Patch")
    echo "👉 Running Shorebird Patch..."
    source shore_bird_ci_cd/shorebird.env 
    shorebird patch ios --no-codesign
    cd learnflutter/ios || exit
    fastlane shorebird_release
    ;;
  "Preview")
    echo "Fetching releases..."
releases=$(shorebird releases list | awk '{print $1}' | tail -n +2)

echo "Which release would you like to preview?"
select version in $releases; do
  if [ -n "$version" ]; then
    shorebird preview --release-version=$version
    break
  else
    echo "Invalid option"
  fi
done
    ;;
 
 
  "Exit")
    echo "👋 Bye!"
    ;;
esac


# #!/bin/bash
# echo "Fetching releases..."
# releases=$(shorebird releases list | awk '{print $1}' | tail -n +2)

# echo "Which release would you like to preview?"
# select version in $releases; do
#   if [ -n "$version" ]; then
#     shorebird preview --release-version=$version
#     break
#   else
#     echo "Invalid option"
#   fi
# done
