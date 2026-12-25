import 'dart:io';

import 'package:ailia/ailia_license.dart';
import 'package:ailia_speech/ailia_speech.dart' as speech;
import 'package:ailia_speech/ailia_speech_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wav/wav.dart';

import 'utils/download_model.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _senseVoice = speech.AILIA_SPEECH_MODEL_TYPE_SENSEVOICE_SMALL;
  static const _whisper =
      speech.AILIA_SPEECH_MODEL_TYPE_WHISPER_MULTILINGUAL_TINY;
  int _model = _senseVoice;
  int _quantization = speech.AILIA_SPEECH_QUANTIZATION_NONE;
  bool _running = false;
  String _result = '';

  Future<File> _download(String folder, String name) {
    return downloadModel(
        'https://storage.googleapis.com/ailia-models/$folder/$name', name,
        (file, size) {
      if (mounted) {
        setState(() => _result = 'Downloading $file ${size ~/ 1024} KB');
      }
    });
  }

  Future<String> _transcribe() async {
    await AiliaLicense.checkAndDownloadLicense();
    final data = await rootBundle.load('assets/demo.wav');
    final wav = await Wav.read(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    final temp = await getTemporaryDirectory();
    final dict = File('${temp.path}/dict.csv');
    final bytes = await rootBundle.load('assets/dict.csv');
    await dict.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));

    final senseVoice = _model == _senseVoice;
    final folder = senseVoice ? 'sensevoice' : 'whisper';
    final encoder = await _download(
        folder,
        senseVoice
            ? (_quantization == speech.AILIA_SPEECH_QUANTIZATION_INT8
                ? 'sensevoice_small_fp16.onnx'
                : 'sensevoice_small.onnx')
            : 'encoder_tiny.opt3.onnx');
    final decoder = await _download(
        folder,
        senseVoice
            ? 'sensevoice_small.model'
            : 'decoder_tiny_fix_kv_cache.opt3.onnx');
    final vad = await _download('silero-vad', 'silero_vad.onnx');
    final segmentation = await _download('pyannote-audio', 'segmentation.onnx');
    final embedding =
        await _download('pyannote-audio', 'speaker-embedding.onnx');

    if (!mounted) return '';
    setState(() => _result = 'Running inference...');
    await WidgetsBinding.instance.endOfFrame;
    final model = AiliaSpeechModel();
    model.create(false, false, speech.AILIA_ENVIRONMENT_ID_AUTO);
    try {
      if (_quantization != speech.AILIA_SPEECH_QUANTIZATION_NONE) {
        model.setQuantizationMode(_quantization);
      }
      model.open(encoder, decoder, vad, 'auto', _model);
      model.diarization(segmentation, embedding);
      model.dictionary(dict);
      final pcm = <double>[];
      for (int i = 0; i < wav.channels.first.length; i++) {
        for (final channel in wav.channels) {
          pcm.add(channel[i]);
        }
      }
      model.pushInputData(pcm, wav.samplesPerSecond, wav.channels.length);
      model.finalizeInputData();
      return model.transcribeBatch().map((text) {
        final speaker = text.personId == speech.AILIA_SPEECH_SPEAKER_ID_UNKNOWN
            ? 'UNK'
            : text.personId.toString();
        return '${text.timeStampBegin} - ${text.timeStampEnd} Speaker.$speaker ${text.text}';
      }).join('\n');
    } finally {
      model.close();
    }
  }

  Future<void> _onRun() async {
    if (_running) return;
    setState(() {
      _running = true;
      _result = 'Loading...';
    });
    try {
      final text = await _transcribe();
      if (mounted) setState(() => _result = text);
    } catch (e) {
      if (mounted) setState(() => _result = 'Error: $e');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Widget _dropdown(String label, int value, Map<int, String> options,
      ValueChanged<int> select) {
    return Row(children: [
      SizedBox(width: 116, child: Text(label)),
      Expanded(
          child: DropdownButton<int>(
        value: value,
        isExpanded: true,
        onChanged: _running
            ? null
            : (item) {
                if (item != null) setState(() => select(item));
              },
        items: options.entries
            .map((option) =>
                DropdownMenuItem(value: option.key, child: Text(option.value)))
            .toList(),
      )),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('ailia Speech Sample')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _dropdown(
                'Model:',
                _model,
                const {
                  _senseVoice: 'SenseVoice Small',
                  _whisper: 'Whisper Tiny',
                },
                (value) => _model = value),
            _dropdown(
                'Quantization:',
                _quantization,
                const {
                  speech.AILIA_SPEECH_QUANTIZATION_NONE: 'NONE',
                  speech.AILIA_SPEECH_QUANTIZATION_INT8: 'INT8',
                },
                (value) => _quantization = value),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _running ? null : _onRun, child: const Text('Run')),
            const SizedBox(height: 16),
            Text(_result),
          ]),
        ),
      ),
    );
  }
}
