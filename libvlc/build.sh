#!/bin/sh
# Builds the libVLC the Android apps ship, from VideoLAN's own sources with every GPL library left out (no x264,
# x265, libdvdread or live555; FFmpeg without --enable-gpl), so the engine is LGPL-2.1 and nothing else
# (docs/design/2026-10-04-files-and-network-libraries.md), plus ../vlc/'s patches, which every libVLC build applies
# (FFmpeg's AVS+ decoder, a decoder made while paused told of the pause, a subtitle file given an ES id no other track
# holds, without which one beside a WMV could never be selected, deinterlace without Yadif, whose code is FFmpeg's GPL
# filter, `libvlc_video_set_sub_margin`, which lifts the subtitles of a player already playing, and
# `libvlc_video_set_subtitle_text_callback`, which hands the app the text of every text subtitle to convert, and Matroska's
# seek reading the subtitle line running at the seek point, which no build here holds yet), vlc/'s, which only
# this one does (VideoLAN's fix that keeps a refused DynamicsProcessing from silencing the AudioTrack, until libvlcjni's
# VLC carries it), and libvlcjni/'s, which change libvlcjni itself: `MediaPlayer.setSubtitleMargin` and
# `MediaPlayer.setSubtitleTextConverter`, the Java bindings of those calls, a subtitle track's codec fourcc
# (`SubtitleTrack.codecFourcc`), which says whether its text is converted, and a build with nothing GPL in it, with Lua, Real RTSP and libzvbi off (teletext falls back to VLC's own
# telx) and every plugin made from a GPL source (../vlc/gpl.sh) deleted before they are linked. 3.6.5-5 and before hold
# Yadif, Lua, Real RTSP, libzvbi and the Dolby Surround decoder (yonto-app/yonto-player#3249).
# 3.6.5-8 adds ../vlc/desktop/0403, `libvlc_video_set_access_unit_callbacks`, which tells the app of each video access unit
# for the Dolby Vision profile 5 software route; 3.6.5-9 adds ../vlc/desktop/0405, `libvlc_video_set_subpicture_callback`,
# which hands that route each picture's subtitles unblended, to draw over the picture it converts, and ../vlc/0206;
# 3.6.5-10 adds ../vlc/0207, the dialogue audio filter and `libvlc_media_player_set_dialogue`, Voice boost and Night mode,
# and 3.6.5-11 has its filter at dialogue-v2, the centre raised as the rest is lowered; 3.6.5-12 adds ../vlc/0208, a video
# output made while paused told of the pause, and libvlcjni/0504, `VideoHelper.release` taking its layout listener off
# the views libVLC let go of by itself; 3.6.5-13 has 0208 let go of the old video output under its lock, without which a
# pause could reach a reused output twice and fail its assert; 3.6.5-14 adds vlc/0301, `freetype-last-font`, a font file
# asked only for a character that no font of the system or the video has, by the text renderer and libass alike.
# Writes a Maven repository holding the AAR: -Pyonto.libvlcRepo=<it> tries it, and what is kept at yonto-app/libvlc-lgpl
# (which settings.gradle.kts pins) is a copy of it.
#
#   tools/libvlc/build.sh [outdir]      outdir defaults to build/libvlc-repo
#
# The work folder is kept, ~/.cache/yonto/libvlc or LIBVLC_WORK. Every run puts the sources back to the pinned commits
# with the patches as they are here and compiles all of libVLC again; what it reuses is VLC's build tools and each ABI's
# third-party libraries, and those only while everything they are made from is the same (contribs_key). About 9 GB; past
# 12 GB it begins from nothing, as removing the folder does. Four cores are left free, unless MAKEFLAGS says otherwise.
#
# Needs macOS or Linux with the Android SDK, JDK 17, NDK 28 (arm64-v8a) and NDK 21 (armeabi-v7a; on an Apple Silicon Mac
# it needs Rosetta, its ndk-build needs arm64 added to its x86_64 host case, and its GNU ar, ranlib, nm, strip, objcopy,
# objdump and readelf crash there, so each is swapped for NDK 28's llvm- one, in both toolchains' bin folders), and
# Homebrew's automake libtool pkg-config gettext meson nasm yasm wget gnu-sed bison flex ragel protobuf coreutils curl, with
# coreutils' and gnu-sed's gnubin and curl's bin first on PATH: libvlcjni checks the Gradle it downloads with GNU sha256sum,
# and macOS 27.3's curl calls a 404 a success when it retries, so VLC never goes on to a file's second address.
set -eu

VLC_ANDROID_TAG=libvlc-3.6.5
LIBVLCJNI_BRANCH=libvlcjni-3.x
LIBVLCJNI_HASH=965e8648717076654f463ae64ee1d008d7ff282d
VERSION=3.6.5-14
: "${ANDROID_SDK:?set ANDROID_SDK}"
: "${NDK_ARM64:?set NDK_ARM64 to NDK 28}"
: "${NDK_ARMV7:?set NDK_ARMV7 to NDK 21}"

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
out="${1:-$root/build/libvlc-repo}"
work="${LIBVLC_WORK:-$HOME/.cache/yonto/libvlc}"
mkdir -p "$work"
cd "$work"

# One run at a time: another checkout's would reset the sources under this one.
if ! mkdir lock 2>/dev/null; then
  if kill -0 "$(cat lock/pid 2>/dev/null)" 2>/dev/null; then
    echo "$work is in use by another build ($(cat lock/pid)); wait for it, or set LIBVLC_WORK" >&2
  else
    echo "$work/lock was left by a build that was killed: remove it if no other is running" >&2
  fi
  exit 1
fi
echo $$ > lock/pid
trap 'rm -rf "$work/lock"' EXIT
trap 'exit 1' HUP INT TERM

if [ "$(du -sk . | cut -f1)" -gt $((12 * 1024 * 1024)) ]; then
  rm -f ./*.key
  rm -rf vlc-android libvlcjni
fi

# Homebrew's autoconf adds -std=gnu23, which the K&R C in FLAC and libsmb2 does not compile under.
export ac_cv_prog_cc_c23=no
# protobuf and protobuf-lite are both contribs, and pkg-config calls that a conflict.
export PKG_CONFIG_IGNORE_CONFLICTS=1
export ANDROID_SDK VLC_LIBJNI_PATH="$work/libvlcjni" GPL_SH="$here/../vlc/gpl.sh"
# libvlc.so says who configured it and where, the Mac's own name unless told.
export VLC_COMPILE_BY=yonto-app VLC_COMPILE_HOST=yonto.app
# libvlc.so and the AAR say which commits they are from, so the same patches make the same ones.
export GIT_COMMITTER_NAME=yonto-app GIT_COMMITTER_EMAIL=336298264+yonto-app@users.noreply.github.com GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"
# The time VLC's version text was compiled at, for the same reason. NDK 21's clang doesn't read it, so armeabi-v7a's differs.
export SOURCE_DATE_EPOCH=1767225600
cores="$(getconf _NPROCESSORS_ONLN)"
export MAKEFLAGS="${MAKEFLAGS:--j$((cores > 5 ? cores - 4 : 1))}"
compile_args="-l --license a"

# restore <repository> <commit> <patch...>: the commit with the patches on it, and none of the files a build made.
restore() {
  repo="$1" commit="$2"
  shift 2
  rm -rf "$repo/.git/rebase-apply"
  git -C "$repo" reset --quiet --hard "$commit"
  git -C "$repo" clean -ffdxq -e /vlc -e /contrib -e /extras/tools
  git -C "$repo" am --quiet --message-id "$@"
}

[ "$(git -C vlc-android describe --tags --exact-match 2>/dev/null)" = "$VLC_ANDROID_TAG" ] || {
  rm -rf vlc-android
  git clone --depth 1 --branch "$VLC_ANDROID_TAG" https://code.videolan.org/videolan/vlc-android.git
}
git -C libvlcjni cat-file -e "$LIBVLCJNI_HASH" 2>/dev/null || {
  rm -rf libvlcjni
  git clone --single-branch --branch "$LIBVLCJNI_BRANCH" https://code.videolan.org/videolan/libvlcjni.git
}
restore libvlcjni "$LIBVLCJNI_HASH" "$here"/libvlcjni/*.patch
cp "$here"/../vlc/*.patch "$here"/../vlc/desktop/0403-*.patch "$here"/../vlc/desktop/0405-*.patch "$here"/vlc/*.patch libvlcjni/libvlc/patches/
vlc="$work/libvlcjni/vlc"
vlc_hash="$(sed -n 's/^VLC_TESTED_HASH=//p' libvlcjni/buildsystem/get-vlc.sh)"
if git -C "$vlc" cat-file -e "$vlc_hash" 2>/dev/null; then
  restore "$vlc" "$vlc_hash" "$work"/libvlcjni/libvlc/patches/*.patch
else
  rm -rf "$vlc"
  (cd libvlcjni && ./buildsystem/get-vlc.sh)
fi

# What a diff changes: the files and the lines it takes out and puts in, never its context, which a patch made for
# another VLC tree (0204, which VLCKit's takes too) may have less of than git writes.
changes_of() {
  sed -n '/^diff --git /,$p' | grep -E '^(diff --git |[-+])' | grep -v -x -e '-- '
}

# Each patch must be in libvlcjni or its VLC as it is here, before and after the build: libvlcjni's own check reads the
# Message-Id alone.
check_patches() {
  repo="$1"
  shift
  for patch in "$@"; do
    id="$(sed -n 's/^Message-Id: <\(.*\)>$/\1/p' "$patch" | head -n 1)"
    commit="$([ -z "$id" ] || git -C "$repo" log --format=%H --fixed-strings --grep="$id" | head -n 1)"
    if [ -z "$commit" ] || [ "$(git -C "$repo" diff-tree -p "$commit" | changes_of)" != "$(changes_of < "$patch")" ]; then
      echo "$repo does not hold $(basename "$patch") as it is now" >&2
      exit 1
    fi
  done
}

check_all_patches() {
  check_patches "$work/libvlcjni" "$here"/libvlcjni/*.patch
  check_patches "$vlc" "$here"/../vlc/*.patch "$here"/../vlc/desktop/0403-*.patch "$here"/../vlc/desktop/0405-*.patch "$here"/vlc/*.patch
}

# contribs_key <abi> <ndk>: everything an ABI's third-party libraries are made from: VLC's recipes and patches for them and
# its build tools, the flags (compile-libvlc.sh, compile_args and NO_OPTIM), the NDK, whose binutils may have been swapped,
# and the paths they hold.
contribs_key() {
  {
    echo "$1 $2 $work $compile_args ${NO_OPTIM:-} $ac_cv_prog_cc_c23 $SOURCE_DATE_EPOCH"
    cat "$2/source.properties" libvlcjni/buildsystem/compile-libvlc.sh
    git -C "$vlc" rev-parse HEAD:contrib HEAD:extras/tools
    find "$2"/toolchains/*/prebuilt | grep -E '/bin/([^/]+-)?(ar|as|ld|nm|objcopy|objdump|ranlib|readelf|strip)$' | sort | tr '\n' '\0' | xargs -0 shasum -a 256
  } | shasum -a 256 | cut -d' ' -f1
}

# reuse <file holding the last key> <key> <folder...>: removes the folders unless they were made under the same key.
reuse() {
  held="$1" key="$2"
  shift 2
  [ "$(cat "$held" 2>/dev/null)" = "$key" ] && return
  rm -f "$held"
  rm -rf "$@"
  echo "$key" > "$held"
}

# libgcrypt's pkg-config file requires a gpg-error.pc that libgpg-error's contrib does not install, so it is written.
build() {
  abi="$1" ndk="$2" tuple="$3"
  prefix="$vlc/contrib/$tuple"
  reuse "contribs-$tuple.key" "$(contribs_key "$abi" "$ndk")" "$prefix" "$vlc/contrib/contrib-android-$tuple"
  mkdir -p "$prefix/lib/pkgconfig"
  printf 'prefix=%s\nlibdir=${prefix}/lib\nincludedir=${prefix}/include\n\nName: gpg-error\nDescription: GnuPG error library\nVersion: 1.50\nCflags: -I${includedir}\nLibs: -L${libdir} -lgpg-error\n' "$prefix" > "$prefix/lib/pkgconfig/gpg-error.pc"
  (cd vlc-android && ANDROID_NDK="$ndk" nice sh buildsystem/compile.sh $compile_args -a "$abi")
}

reuse tools.key "$(uname -m) $work $(git -C "$vlc" rev-parse HEAD:extras/tools)" "$vlc/extras/tools"
git -C "$vlc" checkout --quiet HEAD -- extras/tools
check_all_patches
build arm64-v8a "$NDK_ARM64" aarch64-linux-android
build armeabi-v7a "$NDK_ARMV7" arm-linux-androideabi
check_all_patches

. "$GPL_SH"
core="$(gpl_core_sources "$work/libvlcjni/vlc")"
if [ -n "$core" ]; then
  echo "libvlccore or libvlc is built from GPL sources: $core" >&2
  exit 1
fi

aar="$work/libvlcjni/libvlc/build/outputs/aar/libvlc-dev.aar"

# The libraries say where they, their contribs and the NDK were, in the home folder of whoever builds them. NDK 21's clang
# can't map that away, so it is written over at its own length, and the AAR given the result.
staged="$work/staged"
rm -rf "$staged"
mkdir -p "$staged/jni"
for abi in arm64-v8a armeabi-v7a; do
  library="$work/libvlcjni/libvlc/jni/libs/$abi/libvlc.so"
  LC_ALL=C perl -0777 -pi -e 's/\Q$ENV{HOME}\E/"\/" . "x" x (length($&) - 1)/ge' "$library"
  mkdir "$staged/jni/$abi"
  cp "$library" "$staged/jni/$abi/"
  touch -t 198001010000 "$staged/jni/$abi/libvlc.so"
done
(cd "$staged" && zip -q -X "$aar" jni/arm64-v8a/libvlc.so jni/armeabi-v7a/libvlc.so)
unzip -q "$aar" 'jni/*' -d "$staged/aar"

nm="$(ls "$NDK_ARM64"/toolchains/llvm/prebuilt/*/bin/llvm-nm | head -n 1)"
for target in arm64-v8a:aarch64-linux-android armeabi-v7a:arm-linux-androideabi; do
  abi="${target%%:*}"
  library="$work/libvlcjni/libvlc/jni/libs/$abi/libvlc.so"
  if strings -a "$library" | grep -q -E 'x264 advanced options|live555\.cpp|modules/access/dvd(read|nav)\.c'; then
    echo "$abi libvlc.so still holds GPL code" >&2
    exit 1
  fi
  # What ships is stripped, so the library ndk-build linked it from is read for the entry of each plugin made from a GPL source.
  gpl="$(gpl_plugins "$work/libvlcjni/vlc" "$work/libvlcjni/vlc/build-android-${target#*:}")"
  if [ -z "$gpl" ]; then
    echo "No GPL plugin was found for $abi, and VLC always has some" >&2
    exit 1
  fi
  gpl="$(echo "$gpl" | tr '\n' '|')"
  if "$nm" "$work/libvlcjni/libvlc/jni/obj/local/$abi/libvlc.so" | grep -q -E " (RenderYadif|vbi_decoder_new|vlc_entry__(${gpl}lua|access_realrtsp))\$"; then
    echo "$abi libvlc.so holds a GPL plugin" >&2
    exit 1
  fi
  if ! "$nm" -D "$library" | grep -q ' T libvlc_video_set_sub_margin$' ||
      ! "$nm" -D "$work/libvlcjni/libvlc/jni/libs/$abi/libvlcjni.so" | grep -q ' T Java_org_videolan_libvlc_MediaPlayer_nativeSetSubtitleMargin$'; then
    echo "$abi libVLC cannot set the subtitle margin" >&2
    exit 1
  fi
  if ! "$nm" -D "$library" | grep -q ' T libvlc_video_set_subtitle_text_callback$' ||
      ! "$nm" -D "$work/libvlcjni/libvlc/jni/libs/$abi/libvlcjni.so" | grep -q ' T Java_org_videolan_libvlc_MediaPlayer_nativeSetSubtitleTextConverter$'; then
    echo "$abi libVLC cannot convert the text of its subtitles" >&2
    exit 1
  fi
  if ! "$nm" -D "$library" | grep -q ' T libvlc_video_set_access_unit_callbacks$'; then
    echo "$abi libVLC cannot tell of each video access unit" >&2
    exit 1
  fi
  if ! "$nm" -D "$library" | grep -q ' T libvlc_video_set_subpicture_callback$'; then
    echo "$abi libVLC cannot hand over a picture's subtitles unblended" >&2
    exit 1
  fi
  if ! "$nm" -D "$library" | grep -q ' T libvlc_media_player_set_dialogue$' ||
      ! strings -a "$library" | grep -q 'Voice boost and night mode'; then
    echo "$abi libVLC has no Voice boost and Night mode" >&2
    exit 1
  fi
  if ! strings -a "$library" | grep -q -x 'freetype-last-font' ||
      ! "$nm" "$work/libvlcjni/libvlc/jni/obj/local/$abi/libvlc.so" | grep -q ' ass_set_last_font$'; then
    echo "$abi libVLC takes no last font" >&2
    exit 1
  fi
  if ! cmp -s "$library" "$staged/aar/jni/$abi/libvlc.so"; then
    echo "The AAR's $abi libvlc.so is not the one checked here" >&2
    exit 1
  fi
  if cat "$staged/aar/jni/$abi"/*.so | strings -a | grep -q -F -e "$(hostname)" -e "$HOME" -e /Users/ -e /home/; then
    echo "$abi holds this machine's name or a home folder's path" >&2
    exit 1
  fi
  if ! strings -a "$library" | grep -q 'Enhanced field coded P picture'; then
    echo "$abi libvlc.so has no AVS+ decoder" >&2
    exit 1
  fi
  if ! strings -a "$library" | grep -q 'MLP only supports up to 2 substreams'; then
    echo "$abi libvlc.so has no TrueHD decoder" >&2
    exit 1
  fi
  if ! strings -a "$library" | grep -q 'DynamicsProcessing\.%s triggered an exception'; then
    echo "$abi libvlc.so lets a refused DynamicsProcessing silence the AudioTrack" >&2
    exit 1
  fi
done

dir="$out/app/yonto/vendor/libvlc-lgpl/$VERSION"
mkdir -p "$dir"
cp "$aar" "$dir/libvlc-lgpl-$VERSION.aar"
cat > "$dir/libvlc-lgpl-$VERSION.pom" <<POM
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>app.yonto.vendor</groupId>
  <artifactId>libvlc-lgpl</artifactId>
  <version>$VERSION</version>
  <packaging>aar</packaging>
  <licenses><license><name>LGPL-2.1-or-later</name></license></licenses>
</project>
POM
echo "$dir/libvlc-lgpl-$VERSION.aar"
