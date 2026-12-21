#!/bin/sh
# Builds the VLCKit the iOS, Apple TV and Mac apps ship: VideoLAN's own VLCKit and libVLC sources at the version
# tools/fetch-vlckit.sh pins, configured as VideoLAN configures them but with libbluray on, which their prebuilt
# frameworks leave out, so a Blu-ray ISO plays (docs/design/2026-10-04-files-and-network-libraries.md).
# buildMobileVLCKit.patch turns libbluray on and sets the apps' own deployment targets, which current Xcode needs (the
# Apple TV's is TVVLCKit, VLCKit 3's own framework for tvOS);
# vlc/ holds the patches VLCKit's script applies to VLC beside its own: libbluray building for iOS and tvOS, subtitles
# blended over a hardware decoder's picture once it is converted, blend taking P010, libass's `ssa-font`, the font
# the apps ship, and FFmpeg's TrueHD and MLP decoders, which VLCKit's own patches turn off; ../vlc/ holds the ones both
# libVLC builds apply (FFmpeg's AVS+ decoder, a decoder made while paused told of the pause, a subtitle file given an
# ES id no other track holds, deinterlace without Yadif, which is GPL, `libvlc_video_set_sub_margin`, which lifts the
# subtitles of a player already playing, so the apps keep them above their controls, and
# `libvlc_video_set_subtitle_text_callback`, which hands the apps the text of every text subtitle to convert, and Matroska's
# seek reading the subtitle line running at the seek point, from 3.7.3-9).
# From 3.7.3-10 it applies ../vlc/desktop/0403 too, `libvlc_video_set_access_unit_callbacks`, and vlc/0404 has VideoToolbox,
# which decodes VLCKit's HEVC, tell of each access unit and date its pictures by it, so a Dolby Vision profile 5 picture is
# matched to its RPU (docs/plans/2026-12-10-dolby-vision-5-converted-on-apple.md); from 3.7.3-11 ../vlc/desktop/0405 too,
# `libvlc_video_set_subpicture_callback`, which hands over a profile 5 picture's subtitles unblended, for the app to draw
# over the picture it converts; from 3.7.3-12 ../vlc/0207, the dialogue audio filter and `libvlc_media_player_set_dialogue`,
# Voice boost and Night mode, and from 3.7.3-13 its filter at dialogue-v2, the centre raised as the rest is lowered;
# from 3.7.3-14 vlc/0106, VLCKit's save of the options on each stop made only where they are not ignored, since it
# deadlocked a stop with an audio output storing its volume (yonto-app/yonto-player#4369).
# Nothing GPL is in it: buildMobileVLCKit.patch turns Real RTSP and libzvbi off (teletext falls back to VLC's own telx)
# and deletes every plugin made from a GPL source (../vlc/gpl.sh) before they are linked.
# Writes one tar.xz per platform; what yonto-app/libvlc-lgpl's releases keep (which fetch-vlckit.sh pins) are copies.
#
#   tools/vlckit/build.sh [--clean] [outdir]
#                                       outdir defaults to build/vlckit, and the sources go in build/vlckit-src,
#                                       both under the folder it is run from
#
# A build over sources already there resets VLC to the commit VLCKit pins, applies the patches again and builds on the
# contribs already built, fetching nothing. It starts from nothing with --clean, for a VLCKit tag other than the one the
# sources were fetched for, and when the patches that change a contrib or the Xcode differ from the last build's, since a
# contrib already built is never built again for a change to its rules, and keeps the SDK paths of the Xcode it was built
# with. It says which it does and why.
#
# Needs macOS with Xcode and Homebrew's autoconf automake libtool pkg-config cmake meson ninja nasm gettext ragel.
set -eu

clean=false
if [ "${1:-}" = --clean ]; then
  clean=true
  shift
fi

VLCKIT_TAG=3.7.3
VERSION=3.7.3-14

here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "${1:-build/vlckit}" "${VLCKIT_WORK:-build/vlckit-src}"
out="$(cd "${1:-build/vlckit}" && pwd)"
work="$(cd "${VLCKIT_WORK:-build/vlckit-src}" && pwd)"
cd "$work"

ours="$here/vlc/*.patch $here/../vlc/*.patch $here/../vlc/desktop/0403-*.patch $here/../vlc/desktop/0405-*.patch"
# shellcheck disable=SC2086
contribs="$(grep -l '^+++ b/contrib/' $ours | xargs cat | shasum -a 256 | cut -d' ' -f1)"
xcode="$(xcodebuild -version | tr '\n' ' ')"
why=
if $clean; then
  why="--clean"
elif [ -d VLCKit ] && [ "$(git -C VLCKit describe --tags --exact-match 2>/dev/null)" != "$VLCKIT_TAG" ]; then
  why="the sources are another VLCKit tag's"
elif [ -d VLCKit/libvlc/vlc ] && [ "$(cat .contrib-patches 2>/dev/null)" != "$contribs" ]; then
  why="the patches that change a contrib changed"
elif [ -d VLCKit/libvlc/vlc ] && [ "$(cat .contrib-xcode 2>/dev/null)" != "$xcode" ]; then
  why="the contribs were built with another Xcode"
fi
if [ -n "$why" ]; then
  rm -rf VLCKit
fi
if [ -d VLCKit/libvlc/vlc ]; then
  echo "build.sh: patches only: VLC reset to VLCKit $VLCKIT_TAG's commit, the patches applied again, the contribs built before kept"
else
  echo "build.sh: from nothing (${why:-no sources yet}): VLCKit $VLCKIT_TAG and VLC fetched, every contrib built"
fi
echo "$contribs" > .contrib-patches
echo "$xcode" > .contrib-xcode
[ -d VLCKit ] || git clone --depth 1 --branch "$VLCKIT_TAG" https://code.videolan.org/videolan/VLCKit.git
cd VLCKit
git checkout -q -- buildMobileVLCKit.sh
git apply "$here/buildMobileVLCKit.patch"
# VLCKit's own patches and ours as they are now, so one taken out of tools/ is not applied from the last build.
git checkout -q -- libvlc/patches
git clean -q -f -- libvlc/patches
# shellcheck disable=SC2086
cp $ours libvlc/patches/
network=
if [ -d libvlc/vlc ]; then
  # buildMobileVLCKit.sh's own reset fetches VLC first, which fails whenever VideoLAN's server does; -n skips it.
  pinned="$(sed -n 's/^TESTEDHASH="\([0-9a-f]*\)".*/\1/p' buildMobileVLCKit.sh)"
  (cd libvlc/vlc && { git am --abort 2>/dev/null || true; } && git reset -q --hard "$pinned" && git am -q --message-id ../patches/*.patch)
  network=-n
fi

# Homebrew's autoconf adds -std=gnu23, which the K&R C in some contribs does not compile under.
export ac_cv_prog_cc_c23=no
# configure's link test finds pipe2 in the SDK, which declares it for macOS, iOS and tvOS 27, so vlc_pipe would call a
# weak import that is NULL on an older system, macOS 15's among them (yonto-app/yonto-player#3798).
export ac_cv_func_pipe2=no
export GPL_SH="$here/../vlc/gpl.sh"
./buildMobileVLCKit.sh -f $network
./buildMobileVLCKit.sh -t -f $network
./buildMobileVLCKit.sh -x $network

. "$GPL_SH"
core="$(gpl_core_sources "$work/VLCKit/libvlc/vlc")"
if [ -n "$core" ]; then
  echo "libvlccore or libvlc is built from GPL sources: $core" >&2
  exit 1
fi

check() {
  binary="$1"
  strings -a "$binary" | grep -q 'BluRay demuxer' || { echo "$binary has no libbluray" >&2; exit 1; }
  strings -a "$binary" | grep -q 'Enhanced field coded P picture' || { echo "$binary has no AVS+ decoder" >&2; exit 1; }
  strings -a "$binary" | grep -q 'MLP only supports up to 2 substreams' || { echo "$binary has no TrueHD decoder" >&2; exit 1; }
  nm "$binary" | grep -q ' T _libvlc_video_set_subtitle_text_callback$' || { echo "$binary cannot convert the text of its subtitles" >&2; exit 1; }
  nm "$binary" | grep -q ' T _libvlc_video_set_access_unit_callbacks$' || { echo "$binary tells of no access units" >&2; exit 1; }
  nm "$binary" | grep -q ' T _libvlc_media_player_set_dialogue$' && strings -a "$binary" | grep -q 'Voice boost and night mode' ||
    { echo "$binary has no Voice boost and Night mode" >&2; exit 1; }
  if strings -a "$binary" | grep -q -E 'x264 advanced options|DVDOpen' ||
      nm -a "$binary" | grep -q -E 'RenderYadif|vbi_decoder_new|vlc_entry__(audio_filter_channel_mixer_(dolby|mono)|control_dummy|misc_rtsp|video_filter_rotate)$'; then
    echo "$binary holds GPL code" >&2
    exit 1
  fi
  # The Mac's getentropy is weak too, but it is macOS 10.12's, older than the deployment target.
  archs="$(lipo -archs "$binary")"
  for arch in $archs; do
    imports="$(nm -m -arch "$arch" "$binary")"
    weak="$(echo "$imports" | sed -n 's/.*(undefined) weak external \(_[^ ]*\) (from libSystem)$/\1/p' | grep -v -x _getentropy || true)"
    if [ -n "$weak" ]; then
      echo "$binary ($arch) weak-links libSystem's $weak, which is NULL on a system older than the SDK" >&2
      exit 1
    fi
  done
}
check build/MobileVLCKit.xcframework/ios-arm64/MobileVLCKit.framework/MobileVLCKit
check build/TVVLCKit.xcframework/tvos-arm64/TVVLCKit.framework/TVVLCKit
check build/VLCKit.xcframework/macos-arm64_x86_64/VLCKit.framework/Versions/A/VLCKit

tar -cJf "$out/MobileVLCKit-$VERSION.tar.xz" -C build MobileVLCKit.xcframework
tar -cJf "$out/TVVLCKit-$VERSION.tar.xz" -C build TVVLCKit.xcframework
tar -cJf "$out/VLCKit-$VERSION.tar.xz" -C build VLCKit.xcframework
shasum -a 256 "$out"/*-"$VERSION".tar.xz
