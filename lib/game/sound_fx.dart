import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import 'game_settings.dart';

/// Oyun sesleri. Ses dosyası gerekmez: sesler açılışta kodla üretilip
/// geçici klasöre yazılır, sonra oradan çalınır.
class SoundFx {
  SoundFx._();
  static final SoundFx instance = SoundFx._();

  static const int _sampleRate = 44100;
  final Map<String, String> _paths = {};
  final List<AudioPlayer> _players = [];
  int _next = 0;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      final dir = await Directory.systemTemp.createTemp('sum_merge_sfx');
      final sounds = <String, Float64List>{
        for (int i = 0; i <= 12; i++) 'pop_$i': _pop(i),
        'wrong': _sweep(f0: 220, f1: 140, ms: 160, decay: 3, harmonic: true),
        'hint': _concat([
          _sweep(f0: 784, f1: 784, ms: 110, decay: 4),
          _sweep(f0: 1175, f1: 1175, ms: 170, decay: 4),
        ]),
        'rewind': _sweep(f0: 900, f1: 300, ms: 280, decay: 2, volume: 0.4),
        'star': _sweep(f0: 1319, f1: 1568, ms: 150, decay: 5, volume: 0.45),
        'coin': _concat([
          _sweep(f0: 988, f1: 988, ms: 70, decay: 1, volume: 0.4),
          _sweep(f0: 1319, f1: 1319, ms: 240, decay: 4, volume: 0.4),
        ]),
        'win': _concat([
          _sweep(f0: 523, f1: 523, ms: 110, decay: 3),
          _sweep(f0: 659, f1: 659, ms: 110, decay: 3),
          _sweep(f0: 784, f1: 784, ms: 110, decay: 3),
          _sweep(f0: 1047, f1: 1047, ms: 420, decay: 3),
        ]),
      };
      for (final entry in sounds.entries) {
        final file =
            File('${dir.path}${Platform.pathSeparator}${entry.key}.wav');
        await file.writeAsBytes(_toWav(entry.value));
        _paths[entry.key] = file.path;
      }
      for (int i = 0; i < 5; i++) {
        _players.add(AudioPlayer());
      }
      _ready = true;
    } catch (_) {
      _ready = false; // Ses hazırlanamazsa oyun sessiz devam eder.
    }
  }

  void pop(int value) =>
      _play('pop_${(value.bitLength - 2).clamp(0, 12)}', volume: 0.6);
  void wrong({double volume = 0.5}) => _play('wrong', volume: volume);
  void hint() => _play('hint');
  void rewind() => _play('rewind');
  void star() => _play('star');
  void coin() => _play('coin');
  void win() => _play('win');

  void _play(String name, {double volume = 0.7}) {
    if (!_ready || !GameSettings.instance.soundOn) return;
    final path = _paths[name];
    if (path == null) return;
    final player = _players[_next];
    _next = (_next + 1) % _players.length;
    unawaited(
      player
          .play(DeviceFileSource(path), volume: volume)
          .catchError((Object _) {}),
    );
  }

  // ---------- Ses üretimi ----------

  /// Değer büyüdükçe tonu yükselen "pop" sesi.
  Float64List _pop(int index) {
    final base = 330 * pow(2, index * 2 / 12).toDouble();
    return _sweep(f0: base, f1: base * 1.5, ms: 110, decay: 5, volume: 0.55);
  }

  Float64List _sweep({
    required double f0,
    required double f1,
    required int ms,
    double decay = 4,
    double volume = 0.5,
    bool harmonic = false,
  }) {
    final n = _sampleRate * ms ~/ 1000;
    final out = Float64List(n);
    final attack = _sampleRate * 0.004;
    final release = _sampleRate * 0.004;
    double phase = 0;
    for (int i = 0; i < n; i++) {
      final t = i / n;
      final freq = f0 + (f1 - f0) * t;
      phase += 2 * pi * freq / _sampleRate;
      var env = exp(-decay * t);
      if (i < attack) env *= i / attack;
      if (i > n - release) env *= (n - i) / release;
      var sample = sin(phase);
      if (harmonic) sample = 0.7 * sample + 0.3 * sin(2 * phase);
      out[i] = sample * env * volume;
    }
    return out;
  }

  Float64List _concat(List<Float64List> parts) {
    final total = parts.fold<int>(0, (sum, p) => sum + p.length);
    final out = Float64List(total);
    int offset = 0;
    for (final p in parts) {
      out.setAll(offset, p);
      offset += p.length;
    }
    return out;
  }

  Uint8List _toWav(Float64List samples) {
    final dataLength = samples.length * 2;
    final bytes = ByteData(44 + dataLength);
    void writeText(int offset, String text) {
      for (int i = 0; i < text.length; i++) {
        bytes.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeText(0, 'RIFF');
    bytes.setUint32(4, 36 + dataLength, Endian.little);
    writeText(8, 'WAVE');
    writeText(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little); // PCM
    bytes.setUint16(22, 1, Endian.little); // mono
    bytes.setUint32(24, _sampleRate, Endian.little);
    bytes.setUint32(28, _sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeText(36, 'data');
    bytes.setUint32(40, dataLength, Endian.little);
    for (int i = 0; i < samples.length; i++) {
      final value = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      bytes.setInt16(44 + i * 2, value, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
