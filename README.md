# ailia Speech Flutter Package

!! CAUTION !!
“ailia” IS NOT OPEN SOURCE SOFTWARE (OSS).
As long as user complies with the conditions stated in [License Document](https://ailia.ai/license/), user may use the Software for free of charge, but the Software is basically paid software.

## About ailia Speech

ailia Speech is a library to perform speech recognition using AI. It provides a C API for native applications, as well as a C# API well suited for Unity applications. Using ailia Speech, you can easily integrate AI powered speech recognition into your applications.

## Usage

Create an `AiliaSpeechModel` with `create`, then call `open` with the model
files and language. Use `pushInputData` to supply audio and `transcribe` to
retrieve results. Call `close` when finished. See the sample in `example/`.

For Whisper and SenseVoice Small ONNX models, you can call
`setQuantizationMode(AILIA_SPEECH_QUANTIZATION_INT8)` between `create` and
`open` (1.8.0 or later). Keep the default `AILIA_SPEECH_QUANTIZATION_NONE`
for compiled models.

### Qualcomm QNN on Android

On Android, the plugin bundles `libailia_speech_qnn.so`. Add the QAIRT
`libQnnHtp.so`, `libQnnSystem.so` and the Stub / Skel for the device's Hexagon
generation to your app's `jniLibs/arm64-v8a`. In your app's manifest, set
`android:extractNativeLibs="true"` on `<application>` so that the DSP can load
the Skel, and declare `libcdsprpc.so` as an optional native library when
targeting API level 31 or higher. For supported SoCs, model downloads and Linux
or Windows setup, see `docs/cpp/en/qnn.html` in the SDK package.

### MediaTek Neuron Adapter

On Android, the plugin bundles `libailia_speech_neuron.so`. The device supplies
the Adapter. When targeting API level 31 or higher, declare
`libneuronusdk_adapter.8.mtk.so` and `libneuronusdk_adapter.mtk.so` as optional
native libraries in your app's manifest. For supported SoCs, model downloads
and Linux setup, see `docs/cpp/en/neuron_adapter.html` in the SDK package.

### Opening QNN and Neuron Adapter models

Open the file for the SoC reported by `getModelName()` from your app's local
storage. Pass the same file as the encoder and decoder, with the model type of
the package (`AILIA_SPEECH_MODEL_TYPE_WHISPER_MULTILINGUAL_LARGE_V3` for Large
V3 Turbo). For QNN, call `setQNNGraphSwitching(true)` after `create` and before
`open` to reduce HTP memory use.

```dart
final soc = AiliaSpeechModel.getModelName(); // e.g. "sm7635" or "mt6991"
final ext = soc.startsWith('mt') ? 'neuron' : 'qnn';
final file = File('$modelDirectory/whisper-medium-$soc-int16.$ext');
final speech = AiliaSpeechModel();
speech.create(false, false, ailia_speech_dart.AILIA_ENVIRONMENT_ID_AUTO);
speech.open(file, file, null, 'auto',
    ailia_speech_dart.AILIA_SPEECH_MODEL_TYPE_WHISPER_MULTILINGUAL_MEDIUM);
```

## API specification

The SDK release includes the Flutter API reference in `docs/flutter/en/index.html`.
