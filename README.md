# libVLC, LGPL-only, for Yonto Player on Android

VideoLAN's `libvlc-all` on Maven Central is labelled LGPL but its `libvlc.so` holds GPL code (the x264 encoder and libdvdread).
This is libVLC 3.6.5 built from VideoLAN's own sources with VideoLAN's LGPL contrib option (`--license a`, which passes `--disable-gpl`), so no GPL library is in it and FFmpeg is configured without `--enable-gpl`.
It has no video encoder.
Since 3.6.5-2 it has one change, which the VLCKit below has too: FFmpeg's own decoder for AVS+ (AVS1-P16, the Broadcasting profile), which FFmpeg's master branch gained on 2026-11-02, backported onto the FFmpeg 4.4.5 that VLC's contribs build (`vlc/0200-…patch`, which adds `contrib/src/ffmpeg/avsplus.patch` to VLC).
Since 3.6.5-3 it has a second: a decoder made while the input is paused is told of the pause, so a paused title that is left and come back to draws its picture (`vlc/0201-…patch`, adapted from VLC master's `44a4e0b0b30dd1080ac1003ba50aa4d98ab88c6d`).
The VLCKit archives below have it since 3.7.3-4.
Since 3.6.5-4 it has a third, Android's alone (`libvlc/vlc/0300-…patch`, which VLCKit does not take, having no AudioTrack): VideoLAN's own `f1369aeb95f89d1afb8ebec4403c30b45ff3e863` from VLC 3.0.x, which keeps a DynamicsProcessing effect Android refuses from marking the AudioTrack failed. Without it a 5.1 track played on a DIRECT output, where Android refuses the effect, is never written and plays silent.
Since 3.6.5-5 it has a fourth: a track VLC numbers itself (a subtitle file added beside the video) skips an id a reader already gave another track, so a WMV, whose reader numbers its own tracks from 1, no longer gives its subtitle file the audio's id, which made picking the subtitle pick the audio and draw nothing (`vlc/0202-…patch`). The VLCKit below has it since 3.7.3-6.
Since 3.6.5-6 nothing GPL is in it, as in the VLCKit below since 3.7.3-5: 3.6.5-5 and before held Yadif, Lua, Real RTSP, libzvbi and the Dolby Surround decoder, which VideoLAN's LGPL contrib option does not leave out. Lua, Real RTSP and libzvbi are off (teletext falls back to VLC's own telx), deinterlace is built without Yadif (`vlc/0203-…patch`), and every plugin made from a GPL source file, which `vlc/gpl.sh` lists, joins libvlcjni's module blacklist, so it is never linked (`libvlc/libvlcjni/0501-…patch`, a change to libvlcjni's build).
3.6.5-6 also has `libvlc_video_set_sub_margin`, which sets the subtitles' distance from the foot of the picture on a player already playing, so an app can keep them above its controls (`vlc/0204-…patch`), and its Java binding, `MediaPlayer.setSubtitleMargin` (`libvlc/libvlcjni/0500-…patch`).
Since 3.6.5-10 it has the `dialogue` audio filter and `libvlc_media_player_set_dialogue`, which raise voices against the rest of the sound and narrow the gap between quiet and loud, on the track's own channels before VLC mixes them down, and `libvlc_media_player_set_equalizer` now keeps the other filters in the player's list rather than writing it whole (`vlc/0207-…patch`), which the VLCKit, Windows and Linux builds below have too.
Since 3.6.5-11 its filter is `dialogue-v2`: on a 5.1 or 7.1 track the centre goes up by half the lift and every other channel down by the other half, so the voices come up and the whole stays about as loud, where the build before lowered everything but the centre by the whole lift (`vlc/0207-…patch` as it is now; VLCKit 3.7.3-13, Windows 3.0.22-rc1-9 and Linux 3.0.22-rc1-7 have it too).
Since 3.6.5-12 a video output made while the decoder is paused is told of the pause, so a paused title libVLC decodes itself, which makes its video output only with a decoded picture, draws the picture of a seek rather than holding it for a time that never comes (`vlc/0208-…patch`, as VLC master's `63488e047dfeb25e23e7a210b0c38ff609f86516` does; the VLCKit, Windows and Linux builds below take it from their next build), and `VideoHelper.release` takes its layout listener off the views whether libVLC still holds them or not, where it left one behind each time libVLC had let go of them by itself (`libvlc/libvlcjni/0504-…patch`).
Since 3.6.5-13 that change also lets go of the old video output under its lock, since a video output requested again is the same one, made to play again, and a pause passed on to it in between reached it twice, which fails an assert (`vlc/0208-…patch` as it is now).
Since 3.6.5-14 it has the option `freetype-last-font`, Android's alone: a font file asked only for a character no other font has, by the text renderer after the system's last fallback and by libass after the video's own fonts and the default one, so a device whose fonts lack a character draws it rather than an empty box (`libvlc/vlc/0301-…patch`, which adds a patch of ours to VLC's libass contrib). With the option unset nothing changes. A build also leaves the machine's name and paths out.

Since 3.6.5-9 it has `libvlc_video_set_subpicture_callback` (`vlc/desktop/0405-…patch`, VLCKit's and the Windows and Linux builds' too), which hands an app each picture's subtitles unblended, so the Dolby Vision profile 5 software route draws them over the picture it converts, and `vlc/0206-…patch`.

Since 3.6.5-8 it has `libvlc_video_set_access_unit_callbacks` (`vlc/desktop/0403-…patch`, the Windows and Linux builds' too), which tells an app of each video access unit and the one each picture came from, for the Dolby Vision profile 5 software route.

Since 3.6.5-7 it has `libvlc_video_set_subtitle_text_callback`, which hands an app the text of every text subtitle before it is drawn, each segment the text renderer lays out and each libass event's text outside its override tags, so it can read them in another script, Simplified or Traditional Chinese (`vlc/0205-…patch`), its Java binding, `MediaPlayer.setSubtitleTextConverter` (`libvlc/libvlcjni/0503-…patch`), and a subtitle track's codec fourcc, `SubtitleTrack.codecFourcc`, which tells a text track from one drawn as pictures (`libvlc/libvlcjni/0502-…patch`).
`libvlc/build.sh` fails when the result holds a GPL string or a GPL plugin's symbol, libVLC itself is built from a GPL source, it has no AVS+ or TrueHD decoder, no AudioTrack fix, no subtitle margin, no subtitle text callback, no dialogue filter or no last font, it holds the building machine's name or a home folder's path, or a patch in `vlc/`, `libvlc/vlc/` or `libvlc/libvlcjni/` was not applied.

| | |
| --- | --- |
| Artifact | `app.yonto.vendor:libvlc-lgpl:3.6.5-14` (AAR; arm64-v8a and armeabi-v7a); 3.6.5-13, without the last font, 3.6.5-12, whose change to a video output made while paused can pause a reused one twice, 3.6.5-11, without the change to a video output made while paused, 3.6.5-10, whose dialogue filter lowers everything but the centre by the whole lift, 3.6.5-9, without the dialogue filter, 3.6.5-8, without `libvlc_video_set_subpicture_callback`, 3.6.5-7, without `libvlc_video_set_access_unit_callbacks`, 3.6.5-6, without the subtitle text callback, 3.6.5-5, which holds GPL code and has no subtitle margin, 3.6.5-4, without the fourth change, 3.6.5-3, without the third, 3.6.5-2, without the second, and 3.6.5-1, without any, stay beside it |
| SHA-256 | `b299951d3231423f92fd6bda137b9cc6dff13e1672252a702fdbedd439594940` |
| Licence | LGPL-2.1-or-later (`COPYING.LGPL-2.1`) |
| Source | https://code.videolan.org/videolan/vlc-android (tag `libvlc-3.6.5`), https://code.videolan.org/videolan/libvlcjni (branch `libvlcjni-3.x`, commit `965e8648717076654f463ae64ee1d008d7ff282d`, with `libvlc/libvlcjni/`'s patches), and the VLC commit `c9dde25a62c4612d71250c4eb845154e0ea9e13e` that commit fetches, with `vlc/`'s and `libvlc/vlc/`'s patches |
| Recipe | `libvlc/build.sh`, which needs the Android SDK, NDK 28 and NDK 21, JDK 17 and the tools its header lists; it is the exact script that makes the AAR |

Yonto Player carries the libraries as the shared `libvlc.so` and `libvlcjni.so`, not linked into its own code.
Anyone may replace them with a build of their own from the recipe above.

Use it from Gradle as a Maven repository pinned to a commit of this repository:

```kotlin
maven("https://raw.githubusercontent.com/yonto-app/libvlc-lgpl/<commit>/maven")
```

# VLCKit with libbluray, for Yonto Player on iOS, the Apple TV and the Mac

VideoLAN's prebuilt VLCKit leaves libbluray out (`--disable-bluray`), so it cannot open a Blu-ray disc image.
This is VLCKit 3.7.3 built from VideoLAN's own sources as VideoLAN configures it, with these changes, in `vlckit/` and `vlc/`:

- libbluray is turned on (`buildMobileVLCKit.patch`), and the Mac framework links DiskArbitration, which libbluray uses there.
- The deployment targets are iOS 16.0, tvOS 18.0 and macOS 13.0, since current Xcode refuses VLCKit's iOS 9.0 and tvOS 10.2.
- libbluray's build is patched to build for iOS, which has no DiskArbitration (`vlc/0100-…patch`, which adds `contrib/src/bluray/0002-Build-for-iOS-which-has-no-DiskArbitration.patch` to VLC), and for tvOS, which cannot start a process (`vlc/0101-…patch`, which adds `contrib/src/bluray/0003-Build-for-tvOS-which-cannot-start-a-process.patch`).
- Since 3.7.3-2, subtitles are drawn on iOS and tvOS, where VideoToolbox's pictures have no planes to blend them into and the system has no CJK font an app can open: the video output blends an opaque picture's subtitles once it is converted (`vlc/0102-…patch`), the blend module takes P010 (`vlc/0103-…patch`), and libass takes `--ssa-font`, a font file used instead of the system's (`vlc/0104-…patch`).
- Since 3.7.3-3, AVS+ decodes, with the same FFmpeg change as the libVLC above (`../vlc/0200-…patch`).
- Since 3.7.3-4, Dolby TrueHD and MLP decode: VLCKit's own `0003-Enable-System-DL.patch` turns FFmpeg's mlp decoder, demuxer and parser off, and the TrueHD decoder needs the mlp parser, so a TrueHD track played silent; `vlckit/vlc/0105-…patch` keeps FFmpeg's defaults. 3.7.3-4 also has `../vlc/0201-…patch` (a decoder made while paused is told of the pause), which 3.7.3-3 was built without.
- Since 3.7.3-5, nothing GPL is in it: Real RTSP and libzvbi are off (teletext falls back to VLC's own decoder), deinterlace is built without Yadif (`../vlc/0203-…patch`), and every plugin made from a GPL source file, which `../vlc/gpl.sh` lists, is deleted before linking (`buildMobileVLCKit.patch`). 3.7.3-5 also has `../vlc/0202-…patch` (a subtitle file gets an id no other track holds), which 3.7.3-4 was built before. 3.7.3-5 was built but never released; 3.7.3-6 replaces it.
- Since 3.7.3-6, `libvlc_video_set_sub_margin` sets the subtitles' distance from the foot of the picture on a player already playing, so an app can keep them above its controls (`../vlc/0204-…patch`).
- Since 3.7.3-7, libVLC is configured without `pipe2`, which the Xcode 27 SDKs declare for macOS, iOS and tvOS 27 alone: every earlier build called it through a NULL pointer on its first network read, on macOS 15 and, by its deployment target, older. `build.sh` now also fails when any slice of a framework weak-links a libSystem function but the Mac's `getentropy`.
- Since 3.7.3-8, `libvlc_video_set_subtitle_text_callback` hands an app the text of every text subtitle before it is drawn, so it can read them in another script (`../vlc/0205-…patch`), and `build.sh` fails when the call is missing.
- Since 3.7.3-9, a Matroska seek shows the subtitle line running at the seek point: a subtitle block is read from where it starts, often before the keyframe the seek lands on, so the line waited for the next one; a precise seek now looks through the ten seconds before the seek point for a selected subtitle track's line that runs past it and starts reading there (`../vlc/0206-…patch`). The libVLC builds above and below take it from their next build.
- Since 3.7.3-10, `libvlc_video_set_access_unit_callbacks` tells an app of each video access unit and of the one each picture came from (`../vlc/desktop/0403-…patch`, the Windows and Linux builds' and Android's), and the VideoToolbox decoder, which decodes VLCKit's H.264 and HEVC, tells them too, each frame carrying its access unit's date to its picture whatever its own timestamp (`vlckit/vlc/0404-…patch`), so an app can match a Dolby Vision profile 5 picture to its RPU and draw it in its colours.
- Since 3.7.3-11, `libvlc_video_set_subpicture_callback` hands a `vmem` caller each picture's subtitles unblended, as RGBA regions placed where they would have been blended (`../vlc/desktop/0405-…patch`, the Windows and Linux builds' too), so an app that converts a picture's colours itself can draw them over it in their own.
- Since 3.7.3-12, the `dialogue` audio filter and `libvlc_media_player_set_dialogue` raise voices against the rest of the sound and narrow the gap between quiet and loud, on the track's own channels before VLC mixes them down, and `libvlc_media_player_set_equalizer` keeps the other filters in the player's list rather than writing it whole (`../vlc/0207-…patch`, the Android, Windows and Linux builds' too).
- Since 3.7.3-13, its filter is `dialogue-v2`: on a 5.1 or 7.1 track the centre goes up by half the lift and every other channel down by the other half, so the voices come up and the whole stays about as loud, where the build before lowered everything but the centre by the whole lift.
- Since 3.7.3-14, a player's stop no longer saves libVLC's options where they are ignored, which they are unless an app passes `--no-ignore-config`: VLCKit's own `0015-lib-save-configuration-after-playback-parse.patch` saved them on every stop and every parsed media's release, taking their lock for reading twice, and on Darwin a writer queued between the two (the audio output storing its volume as another player's sound starts) deadlocked the stop (`vlckit/vlc/0106-…patch`, the check libVLC's own save on release makes).

Like VideoLAN's, it is built with `--disable-gpl`, and `build.sh` fails when the result holds no libbluray, no AVS+ decoder, no TrueHD decoder, a GPL string or a GPL plugin's symbol, a weak libSystem import, or when libVLC itself is built from a GPL source.

| | |
| --- | --- |
| Artifacts | `MobileVLCKit-3.7.3-14.tar.xz` (iOS: arm64, and arm64 and x86_64 for the simulator), `TVVLCKit-3.7.3-14.tar.xz` (tvOS: arm64, and arm64 and x86_64 for the simulator) and `VLCKit-3.7.3-14.tar.xz` (the Mac: arm64 and x86_64), on this repository's release `vlckit-3.7.3-14` (earlier versions stay on their own releases) |
| SHA-256 | `d605974adc3c56d9c93bd4391c0a206882f89843df7b4c5d696ddce599e9e182` (MobileVLCKit), `33868c387a323264845b6ad8f6537295106cdfbcf2956142f152f9051cbd1688` (TVVLCKit), `91aadc9d560c84589d6e5da3e2e40640047f0e3bb48135a49b7d36a834eb02f7` (VLCKit) |
| Licence | LGPL-2.1-or-later (`COPYING.LGPL-2.1`) |
| Source | https://code.videolan.org/videolan/VLCKit (tag `3.7.3`), and the VLC commit and patches that tag's `buildMobileVLCKit.sh` fetches and applies, with `vlckit/vlc/`'s, `vlc/`'s and, since 3.7.3-10, `vlc/desktop/0403-…patch` and, since 3.7.3-11, `0405-…patch`, and since 3.7.3-12 `vlc/0207-…patch` (not the rest of `vlc/desktop/`) |
| Recipe | `vlckit/build.sh`, which needs macOS with Xcode and the tools its header lists; it is the exact script that makes the archives. Run again over its own sources it changes the patches alone, keeping the contribs and fetching nothing; `--clean`, a new VLCKit tag, a change to a patch that changes a contrib or a new Xcode starts from nothing |

Yonto Player embeds the framework as a dynamic framework, not linked into its own code, so anyone may replace it with a build of their own from the recipe above.

# libVLC, LGPL-only, for Yonto Player on Windows

This is libVLC 3.0.22-rc1 for Windows x64, built from VideoLAN's own VLC sources with mingw-w64 in the Docker image VideoLAN's CI builds Windows 3.0 in, as its `extras/package/win32/build.sh` builds it.
The contribs are built with `--disable-gpl --disable-gnuv3`, so no GPL or LGPLv3 library is in it (no x264, x265, a52, dca, faad2, mad, libmpeg2, libdvdread, libdvdnav, libdvdcss, live555, GnuTLS or libzvbi) and FFmpeg is configured without `--enable-gpl`; libbluray is kept, so a Blu-ray disc image plays.
Unlike Android's single `libvlc.so`, each VLC module is its own DLL, and some of VLC 3's own modules are GPL (Lua, the Real RTSP access and demuxer, the playlist exporters, the file logger, DirectShow and BDA capture), so every plugin built from a GPL source file is left out, by a scan of the sources each one is made from.
It has the two changes in `vlc/` that the Android build has (FFmpeg's AVS+ decoder, and a decoder made while paused told of the pause), the deinterlace plugin built without Yadif, whose code is FFmpeg's GPL filter, falling back to its automatic mode when Yadif is asked for (`vlc/0203-…patch`, which was `vlc/desktop/0400-…patch` until VLCKit 3.7.3-6 took it too), and one of its own: `vlc/desktop/0401-…patch` has libVLC trust its plugins cache by a plugin's size alone, since a Windows app package (MSIX) installs every file with the time it was installed, which would otherwise leave every plugin opened on each start.
Since 3.0.22-rc1-3 it also has the Android build's third, `vlc/0202-…patch` (a subtitle file given an id no other track holds), and a fifth of its own, which the Linux build has too: `vlc/desktop/0402-…patch` has `vmem` offer its format callback a picture's visible size rather than the size its decoder pads it to, so a picture drawn from memory keeps its shape.
Since 3.0.22-rc1-4 it has a sixth, which the Linux build has too: `vlc/desktop/0403-…patch` adds `libvlc_video_set_access_unit_callbacks()`, which tells a `vmem` caller of each video access unit as avcodec is given it and of the access unit each picture was decoded from, so Yonto Player can apply a Dolby Vision profile 5 picture's own RPU, which FFmpeg 4.4 drops.
Since 3.0.22-rc1-5 it has a seventh, which the Linux build has since 3.0.22-rc1-3: `vlc/0204-…patch` (`libvlc_video_set_sub_margin`, VLCKit 3.7.3-6's and Android 3.6.5-6's), which sets the subtitles' distance from the foot of the picture on a player already playing, so an app can keep them above its controls.
Since 3.0.22-rc1-6 it has an eighth, which the Linux build has since 3.0.22-rc1-4: `vlc/0205-…patch` (`libvlc_video_set_subtitle_text_callback`, VLCKit 3.7.3-8's and Android 3.6.5-7's), which hands an app the text of every text subtitle before it is drawn, so it can read them in another script.

Since 3.0.22-rc1-7 it has `vlc/0206-…patch` (Matroska's seek showing the subtitle line running at the seek point) and `vlc/desktop/0405-…patch` (`libvlc_video_set_subpicture_callback`, each picture's subtitles handed over unblended, so Yonto Player draws them over a profile 5 picture it converts rather than converting them with it), which the Linux build has since 3.0.22-rc1-5.
Since 3.0.22-rc1-8 it has `vlc/0207-…patch`, the `dialogue` audio filter and `libvlc_media_player_set_dialogue`, which raise voices against the rest of the sound and narrow the gap between quiet and loud, on the track's own channels before VLC mixes them down, and `libvlc_media_player_set_equalizer` now keeps the other filters in the player's list rather than writing it whole, which the Linux build has since 3.0.22-rc1-6.
Since 3.0.22-rc1-9 its filter is `dialogue-v2`: on a 5.1 or 7.1 track the centre goes up by half the lift and every other channel down by the other half, so the voices come up and the whole stays about as loud, where the build before lowered everything but the centre by the whole lift, which the Linux build has since 3.0.22-rc1-7.
`libvlc-windows/build.sh` fails when a GPL or LGPLv3 contrib is in the result, a patch was not applied, or libVLC lacks a call its patches add.

| | |
| --- | --- |
| Artifact | `libvlc-windows-x64-3.0.22-rc1-9.zip` (`libvlc.dll`, `libvlccore.dll`, `plugins/`, `sdk/` with the headers and import libraries, and `vlc-cache-gen.exe`), on this repository's release `libvlc-windows-3.0.22-rc1-9` (earlier versions stay on their own releases) |
| SHA-256 | `d374bc0c66050a7f26357a912d0efd5a6a0568cd6c4b5cc8824ceda08d265fe6` |
| Licence | LGPL-2.1-or-later (`COPYING.LGPL-2.1`) |
| Source | https://code.videolan.org/videolan/vlc (branch `3.0.x`, commit `c9dde25a62c4612d71250c4eb845154e0ea9e13e`), with `vlc/`'s 0200 to 0205 and `vlc/desktop/`'s 0401, 0402 and 0403 |
| Recipe | `libvlc-windows/build.sh`, which needs Docker able to run linux/amd64 images; it is the exact script that makes the zip |

Yonto Player carries the libraries as the DLLs `libvlc.dll` and `libvlccore.dll` and the plugins beside them, not linked into its own code.
Anyone may replace them with a build of their own from the recipe above.

# libVLC, LGPL-only, for Yonto Player on Linux

This is libVLC 3.0.22-rc1 for Linux x64, from the same VLC commit with the same patches and the same GPL exclusions as the Windows build above, built natively in Debian 11 (from snapshot.debian.org, since 11 has left Debian's mirrors), so it runs on any distribution with glibc 2.31 or later.
What belongs to the viewer's system stays the system's and is not in it: X11 and xcb, OpenGL, fontconfig and FreeType, ALSA and PulseAudio, D-Bus, VA-API and VDPAU.
The codecs, demuxers and libass are VLC's contribs, linked into the plugins.
libva, libvdpau and xcb's smaller libraries have to match the viewer's system, but FFmpeg and the X11 video output are linked to them, so a copy of each from Debian 11 is in `fallback/` (MIT), which Yonto Player loads only where the system has none.
It has the Windows build's changes, `vlc/desktop/0402-…patch` (VLC's `vmem` offers its format callback a picture's visible size rather than the one its decoder pads it to, which otherwise scaled the picture out of its shape), since 3.0.22-rc1-2 `vlc/desktop/0403-…patch` (each video access unit told to the app with the one each picture came from), since 3.0.22-rc1-3 `vlc/0204-…patch` (`libvlc_video_set_sub_margin`), since 3.0.22-rc1-4 `vlc/0205-…patch` (`libvlc_video_set_subtitle_text_callback`), since 3.0.22-rc1-6 `vlc/0207-…patch` (the `dialogue` audio filter and `libvlc_media_player_set_dialogue`), and since 3.0.22-rc1-7 that filter at `dialogue-v2` among them.
What both desktop scripts share (VLC's sources and patches, the contribs, and the scan that leaves out every plugin built from a GPL source) is `vlc/build-common.sh`, whose scan is `vlc/gpl.sh`, which the VLCKit build sources too.
`libvlc-linux/build.sh` fails when a GPL or LGPLv3 contrib is in the result, a patch was not applied, a plugin holds GPL code, FFmpeg is not LGPL-2.1 or has no AVS+ decoder, libVLC lacks a call its patches add, a symbol needs a glibc newer than 2.31, or a plugin needs a library that is neither in it nor every desktop's.

| | |
| --- | --- |
| Artifact | `libvlc-linux-x64-3.0.22-rc1-7.tar.gz` (`libvlc.so.5`, `libvlccore.so.9`, `vlc/plugins/` with its `plugins.dat`, `vlc/` with the plugins' shared helpers, `fallback/` and `COPYING.LIB`), on this repository's release `libvlc-linux-3.0.22-rc1-7` (earlier versions stay on their own releases) |
| SHA-256 | `4457673c00b5ae317301bfdfe06d64fd2d283237b45d353c6134cd43e29f1060` |
| Licence | LGPL-2.1-or-later (`COPYING.LGPL-2.1`); the `fallback/` libraries are libva's and libvdpau's MIT and X.Org's MIT |
| Source | https://code.videolan.org/videolan/vlc (branch `3.0.x`, commit `c9dde25a62c4612d71250c4eb845154e0ea9e13e`), with `vlc/`'s and `vlc/desktop/`'s patches; Debian 11's libva, libvdpau, libxcb and libXfixes for `fallback/` |
| Recipe | `libvlc-linux/build.sh` and its `Dockerfile`, which need Docker able to run linux/amd64 images; it is the exact script that makes the archive |

Yonto Player carries the libraries as the shared `libvlc.so.5` and `libvlccore.so.9` and the plugins beside them, not linked into its own code.
Anyone may replace them with a build of their own from the recipe above.

# The AppImage runtime's source, for Yonto Player on Linux

Yonto Player's Linux AppImage starts with the AppImage project's type2 runtime, release 20251108, used exactly as the project publishes it (`runtime-x86_64`, SHA-256 `2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d`).
It is one program, statically linked with libfuse 3.15.0, which is LGPL-2.1-only, and with musl, mimalloc, squashfuse, zstd and zlib, which are under permissive licences.
Its source is kept here, on the release `appimage-runtime-20251108`, so it is offered from the same place as Yonto Player's other LGPL code.

| | |
| --- | --- |
| `type2-runtime-20251108.tar.gz` | The runtime's source at its tag 20251108, from https://github.com/AppImage/type2-runtime, with its build scripts and `patches/libfuse/mount.c.diff`, the one change it makes to libfuse. SHA-256 `4c4f6df4647c9f01f871d7edd3716d8aeeffda9d22ffbebe3fccd95a6ab52c95` |
| `fuse-3.15.0.tar.xz` | libfuse 3.15.0 as its project released it, the archive the runtime's `scripts/common/install-dependencies.sh` downloads and checks. SHA-256 `70589cfd5e1cff7ccd6ac91c86c01be340b227285c5e200baa284e401eea2ca0` |
| Licence | LGPL-2.1-only for libfuse (`COPYING.LGPL-2.1`); MIT for the runtime (its `LICENSE`) |
| Recipe | The runtime's `BUILD.md` and `scripts/`, which build it in Alpine Linux with libfuse patched and linked statically; anyone may build it again with a libfuse of their own and put it in place of the runtime at the start of the AppImage |
