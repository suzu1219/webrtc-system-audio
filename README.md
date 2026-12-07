# webrtc-system-audio

Patches for [WebRTC](https://webrtc.googlesource.com/src) that add **sending the
audio a computer plays out** ("system audio" or "screen audio") as a first-class
feature, plus two fixes for low-latency H.264 screen sharing on Apple platforms.

They were written for a Mac → iPhone screen sharing app (whole screen plus its
sound, mostly for visual novels), but nothing in them is specific to that app.

[日本語の説明は下にあります](#日本語)

## The patches

| Patch | What it does |
|---|---|
| `0001` Add system audio sending with music fidelity | Audio sources that deliver their own audio (no microphone, no voice processing, ADM left alone), W3C-style content hints, music sent as stereo Opus at 128 kbps without DTX and without SDP munging, a ScreenCaptureKit system audio capturer for macOS 13+, a playout-only audio device module for iOS, and Objective-C/Swift API. Includes unit tests, an end-to-end integration test, an example and a README (`modules/system_audio_capture/README.md`). |
| `0002` Advertise H.264 level 5.2 on macOS and newer iOS devices | The Objective-C SDK advertised level 3.1 on macOS and 4.1 on unknown iOS devices. Desktop-sized frames (e.g. 1812×1178 at 60 fps) then fail in the VideoToolbox encoder and the call silently falls back to VP8. |
| `0003` Use VideoToolbox low-latency rate control in the H.264 encoder | Requests `kVTVideoEncoderSpecification_EnableLowLatencyRateControl` (iOS 14.5+, macOS 11.3+), falling back to regular rate control if the session cannot be created with it. Without it the encoder overshoots low targets and the excess queues in the pacer; in our Wi-Fi tests the pacer delay dropped from 80–110 ms to a few milliseconds. |

## Applying them

The patches are made against WebRTC commit
`b8f77ebd4857fd0ac8879672869a573eaab480d9` (2026-12-05). Fetch WebRTC with
[depot_tools](https://webrtc.googlesource.com/src/+/main/docs/native-code/development/)
as usual (`fetch --nohooks webrtc_ios` for Apple platforms), then:

```sh
./apply.sh path/to/webrtc/src
```

This checks out the base commit on a new branch `system-audio` and applies the
patches with `git am`. Later WebRTC commits may need small conflict fixes.

## Using the system audio API

Sending from a Mac (requires the Screen Recording permission):

```swift
let factory = RTCPeerConnectionFactory()
if let source = factory.systemAudioSource() {   // nil before macOS 13
  let track = factory.audioTrack(with: source, trackId: "system_audio")
  peerConnection.add(track, streamIds: ["screen_audio"])
}
```

Receiving on iOS without turning the audio session into a voice call:

```swift
let factory = RTCPeerConnectionFactory(
    forPlayoutOnlyWithEncoderFactory: RTCDefaultVideoEncoderFactory(),
    decoderFactory: RTCDefaultVideoDecoderFactory())
```

The C++ API, options and the full list of tests are described in
`modules/system_audio_capture/README.md` (added by patch 0001).

### Tips from using it

* Give audio and video **different stream ids**. In the same stream, WebRTC
  synchronizes them and delays the video to match the audio jitter buffer.
* For screen sharing over Wi-Fi, set a **minimum bandwidth estimate**
  (`setBweMinBitrateBps`, e.g. 6 Mbps). Otherwise the estimate can drop to
  0.5 Mbps on a Wi-Fi latency spike and, while the screen is static, never
  recover; the next large change then waits hundreds of milliseconds in the pacer.

## License

Same as WebRTC: BSD 3-clause, see [LICENSE](LICENSE) and [PATENTS](PATENTS).

---

## 日本語

[WebRTC](https://webrtc.googlesource.com/src) に「パソコンが鳴らしている音（画面の音）を送る」機能を正式に足す差分と、Apple の機器で H.264 の画面共有を低遅延にする直し2つです。

| 差分 | 中身 |
|---|---|
| `0001` | 画面の音を送る機能。マイクを開かず、声向けの加工（エコー消しなど）をせず、音楽向けにステレオ・128kbps で送る。macOS 13 以降は ScreenCaptureKit で取り込む。iPhone 側は通話モードにならない再生専用の鳴らし方。テストと例つき |
| `0002` | H.264 のレベルを 5.2 まで名乗る。今までは Mac で 3.1 だったため、大きな画面で圧縮に失敗して VP8 に落ちていた |
| `0003` | VideoToolbox の「低遅延の量の調整」を使う。Wi-Fi の実験で送り待ちが 80〜110ms から数ms に減った |

当て方は上の「Applying them」、使い方は「Using the system audio API」を見てください。ライセンスは WebRTC と同じ BSD 3-clause です。
