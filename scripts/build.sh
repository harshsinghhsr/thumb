#!/bin/zsh
# Builds Thumb.app.
#
#   scripts/build.sh           build into build/
#   scripts/build.sh run       build and open it
#   scripts/build.sh install   build, move it to /Applications and open it
#   scripts/build.sh dmg       build build/Thumb.dmg to share, for Apple silicon and Intel
#
# Set SIGN_IDENTITY to choose a signing certificate. The first one found is used otherwise,
# except for the disk image: a personal certificate would put its owner's email address in every copy.
set -euo pipefail
cd "${0:A:h}/.."

mode=${1:-build}
[[ $mode == (build|run|install|dmg) ]] || { echo "Usage: $0 [run|install|dmg]" >&2; exit 64 }

flags=(-c release)
[[ $mode == dmg ]] && flags+=(--arch arm64 --arch x86_64)
swift build $flags
binary="$(swift build $flags --show-bin-path)/Thumb"

# Put the app together outside the project: folders that sync to a cloud add file attributes codesign refuses.
work=$(mktemp -d)
trap 'rm -rf $work' EXIT
app=$work/Thumb.app
mkdir -p $app/Contents/{MacOS,Resources} $work/icon.iconset
cp $binary $app/Contents/MacOS/Thumb
cp Resources/Info.plist $app/Contents/Info.plist

if [[ $mode == dmg ]]; then # debugging details hold the folder names of whoever built it
  strip -Sx $app/Contents/MacOS/Thumb
  if grep -aqF "$HOME" $app/Contents/MacOS/Thumb; then echo "The app still contains $HOME, so it was not packed." >&2; exit 1; fi
fi

$binary --icon $work/icon.png
for size in 16 32 128 256 512; do
  sips -z $size $size $work/icon.png --out $work/icon.iconset/icon_${size}x${size}.png >/dev/null
  sips -z $((size * 2)) $((size * 2)) $work/icon.png --out $work/icon.iconset/icon_${size}x${size}@2x.png >/dev/null
done
iconutil -c icns $work/icon.iconset -o $app/Contents/Resources/AppIcon.icns

# A real certificate keeps the Accessibility permission across rebuilds. Without one, macOS asks again each time.
[[ $mode == dmg ]] && : ${SIGN_IDENTITY:=-}
identity=${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/[0-9]+\)/ && !seen {print $2; seen = 1}')}
xattr -cr $app
if [[ -z $identity ]] || ! codesign --force --sign $identity $app 2>/dev/null; then
  codesign --force --sign - $app
  echo "Signed without a certificate, so macOS will ask for Accessibility access again after each build."
fi

if [[ $mode == dmg ]]; then
  mkdir $work/dmg
  mv $app $work/dmg/
  ln -s /Applications $work/dmg/Applications
  cp Resources/dmg-readme.txt "$work/dmg/Read me first.txt"
  mkdir -p build
  hdiutil create -quiet -ov -volname Thumb -srcfolder $work/dmg -format UDZO build/Thumb.dmg
  echo "Built build/Thumb.dmg"
  exit
fi

target=build/Thumb.app
[[ $mode == install ]] && target=/Applications/Thumb.app
if [[ -e $target && $(defaults read "${target:A}/Contents/Info" CFBundleIdentifier 2>/dev/null) != io.github.harshsinghhsr.thumb ]]; then
  echo "$target is a different app, so it was left alone." >&2
  exit 1
fi

# Two copies running at once would both answer every click.
if [[ $mode != build ]] && pkill -x Thumb; then sleep 1; fi
rm -rf $target
mkdir -p ${target:h}
ditto $app $target
echo "Built $target"
if [[ $mode != build ]]; then open $target; fi
