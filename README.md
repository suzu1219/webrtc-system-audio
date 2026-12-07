# webrtc-system-audio

[WebRTC](https://webrtc.googlesource.com/src) に「パソコンが鳴らしている音（画面の音）を送る」機能を正式に足す差分と、Apple の機器で H.264 の画面共有を低遅延にする直し2つです。

Mac の画面と音を iPhone に送るアプリ（主にノベルゲーム用）のために作りましたが、中身はそのアプリに限らず使えます。

## 差分

| 差分 | 中身 |
|---|---|
| `0001` 画面の音を音楽向けの質で送る | 自分で音を用意する音源（マイクを開かない・声向けの加工をしない・音の機器の設定を変えない）。W3C に合わせた中身の種類の指定。音楽はステレオの Opus・128kbps・無音の間引き（DTX）なしで送る（SDP の書き換えは要らない）。macOS 13 以降は ScreenCaptureKit で取り込む。iPhone 側は通話モードにならない再生専用の鳴らし方。Objective-C・Swift から使える。テスト・つないで試すテスト・例・説明（`modules/system_audio_capture/README.md`）つき |
| `0002` macOS と新しい iOS 機で H.264 のレベル 5.2 を名乗る | 今までは Mac で 3.1、分からない iOS 機で 4.1 を名乗っていた。そのため画面ほどの大きさ（例：1812×1178・60fps）だと VideoToolbox の圧縮に失敗し、知らないうちに VP8 に落ちていた |
| `0003` H.264 の圧縮で VideoToolbox の低遅延の量の調整を使う | `kVTVideoEncoderSpecification_EnableLowLatencyRateControl`（iOS 14.5 以降・macOS 11.3 以降）を使う。これで作れないときは普通の調整に戻る。これが無いと低い目標を超えて出し、あふれた分が送り待ちにたまる。Wi-Fi の実験では送り待ちが 80〜110ms から数ms に減った |

## 当て方

WebRTC のコミット `b8f77ebd4857fd0ac8879672869a573eaab480d9`（2026-12-05）に合わせて作ってあります。
いつもどおり [depot_tools](https://webrtc.googlesource.com/src/+/main/docs/native-code/development/) で WebRTC を取ってきて（Apple 向けは `fetch --nohooks webrtc_ios`）、次を打ちます。

```sh
./apply.sh path/to/webrtc/src
```

元のコミットを新しいブランチ `system-audio` に出し、`git am` で差分を当てます。
もっと新しい WebRTC では、少しぶつかりを直す必要があるかもしれません。

## 画面の音を送る使い方

Mac から送る（画面収録の許可が要ります）：

```swift
let factory = RTCPeerConnectionFactory()
if let source = factory.systemAudioSource() {   // macOS 13 より前は nil
  let track = factory.audioTrack(with: source, trackId: "system_audio")
  peerConnection.add(track, streamIds: ["screen_audio"])
}
```

iPhone で、音の設定を通話にしないで受ける：

```swift
let factory = RTCPeerConnectionFactory(
    forPlayoutOnlyWithEncoderFactory: RTCDefaultVideoEncoderFactory(),
    decoderFactory: RTCDefaultVideoDecoderFactory())
```

C++ からの使い方・設定・テストの一覧は `modules/system_audio_capture/README.md`（0001 で足されます）にあります。

### 使ってみて分かったこと

* 音と映像は**別のストリーム ID** にしてください。同じだと WebRTC が両方を合わせようとして、音の待ち合わせの分だけ映像が遅れます。
* Wi-Fi で画面を共有するときは、**帯域の見積もりの下限**（`setBweMinBitrateBps`、例：6 Mbps）を決めてください。決めないと、Wi-Fi が一瞬遅れたときに見積もりが 0.5 Mbps まで下がり、画面が動かないあいだは戻りません。次に画面が大きく変わったとき、送り待ちで数百ms 待つことになります。

## ライセンス

WebRTC と同じ BSD 3-clause です。[LICENSE](LICENSE) と [PATENTS](PATENTS) を見てください。
