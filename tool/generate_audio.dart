// ignore_for_file: avoid_print, unused_local_variable
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  final dir = Directory('assets/audio');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }

  // 1. Chime Pro (tono moderno y armónico con ataque brillante)
  generateHarmonicTone(
    'assets/audio/sound_chime.wav',
    freqs: [880.0, 1320.0, 1760.0],
    weights: [0.6, 0.3, 0.15],
    durationSec: 0.18,
  );

  // 2. Doble Bip Clásico deportivo (Pip-pip estilo Casio G-Shock / Gymboss)
  generateDoubleBeep(
    'assets/audio/sound_double_beep.wav',
    freq: 1760.0,
    burstSec: 0.05,
    silenceSec: 0.04,
  );

  // 3. Tono Digital Enérgico (1200Hz limpio y penetrante)
  generateHarmonicTone(
    'assets/audio/sound_digital.wav',
    freqs: [1200.0, 2400.0],
    weights: [0.75, 0.25],
    durationSec: 0.12,
  );

  // 4. Bip de cuenta regresiva (bip de proximidad dinámico)
  generateHarmonicTone(
    'assets/audio/beep_countdown.wav',
    freqs: [1000.0, 1500.0],
    weights: [0.7, 0.3],
    durationSec: 0.12,
  );

  // 5. Beep largo de finalización (acorde triunfal sostenido y armónico)
  generateHarmonicTone(
    'assets/audio/beep_long.wav',
    freqs: [1046.5, 1318.5, 1567.98], // Do-Mi-Sol mayor brillante
    weights: [0.5, 0.3, 0.25],
    durationSec: 0.85,
  );

  // Reemplazar beep_short por defecto con el nuevo Chime Pro enriquecido
  File('assets/audio/sound_chime.wav').copySync('assets/audio/beep_short.wav');

  print('Audio files generated successfully!');
}

void generateHarmonicTone(
  String path, {
  required List<double> freqs,
  required List<double> weights,
  required double durationSec,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final dataSize = numSamples * 2;
  final fileSize = 36 + dataSize;

  final bytes = BytesBuilder();
  _writeWavHeader(bytes, fileSize, dataSize, sampleRate);

  final attackSamples = (sampleRate * 0.008).toInt();
  final decaySamples = (sampleRate * 0.03).toInt();

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    double envelope = 1.0;
    if (i < attackSamples) {
      envelope = i / attackSamples;
    } else {
      // Decaimiento exponencial suave
      envelope = exp(-4.0 * (i - attackSamples) / (numSamples - attackSamples));
    }

    double sampleSum = 0.0;
    for (int j = 0; j < freqs.length; j++) {
      sampleSum += weights[j] * sin(2.0 * pi * freqs[j] * t);
    }

    final sampleVal = (sampleSum * envelope * 30000.0).clamp(-32768.0, 32767.0).toInt();
    final sampleData = ByteData(2)..setInt16(0, sampleVal, Endian.little);
    bytes.add(sampleData.buffer.asUint8List());
  }

  File(path).writeAsBytesSync(bytes.toBytes());
  print('Generated $path');
}

void generateDoubleBeep(
  String path, {
  required double freq,
  required double burstSec,
  required double silenceSec,
}) {
  const sampleRate = 44100;
  final burstSamples = (sampleRate * burstSec).toInt();
  final silenceSamples = (sampleRate * silenceSec).toInt();
  final totalSamples = burstSamples * 2 + silenceSamples;
  final dataSize = totalSamples * 2;
  final fileSize = 36 + dataSize;

  final bytes = BytesBuilder();
  _writeWavHeader(bytes, fileSize, dataSize, sampleRate);

  int sampleIdx = 0;

  // Burst 1
  for (int i = 0; i < burstSamples; i++, sampleIdx++) {
    final t = sampleIdx / sampleRate;
    final env = sin(pi * i / burstSamples);
    final val = (env * 28000.0 * sin(2.0 * pi * freq * t)).toInt();
    final sampleData = ByteData(2)..setInt16(0, val, Endian.little);
    bytes.add(sampleData.buffer.asUint8List());
  }

  // Silence
  for (int i = 0; i < silenceSamples; i++, sampleIdx++) {
    final sampleData = ByteData(2)..setInt16(0, 0, Endian.little);
    bytes.add(sampleData.buffer.asUint8List());
  }

  // Burst 2 (ligeramente más agudo para dar musicalidad)
  for (int i = 0; i < burstSamples; i++, sampleIdx++) {
    final t = sampleIdx / sampleRate;
    final env = sin(pi * i / burstSamples);
    final val = (env * 30000.0 * sin(2.0 * pi * (freq * 1.15) * t)).toInt();
    final sampleData = ByteData(2)..setInt16(0, val, Endian.little);
    bytes.add(sampleData.buffer.asUint8List());
  }

  File(path).writeAsBytesSync(bytes.toBytes());
  print('Generated $path');
}

void _writeWavHeader(BytesBuilder bytes, int fileSize, int dataSize, int sampleRate) {
  bytes.add('RIFF'.codeUnits);
  final b1 = ByteData(4)..setUint32(0, fileSize, Endian.little);
  bytes.add(b1.buffer.asUint8List());
  bytes.add('WAVE'.codeUnits);

  bytes.add('fmt '.codeUnits);
  final b2 = ByteData(4)..setUint32(0, 16, Endian.little);
  bytes.add(b2.buffer.asUint8List());
  final b3 = ByteData(2)..setUint16(0, 1, Endian.little); // PCM
  bytes.add(b3.buffer.asUint8List());
  final b4 = ByteData(2)..setUint16(0, 1, Endian.little); // Mono
  bytes.add(b4.buffer.asUint8List());
  final b5 = ByteData(4)..setUint32(0, sampleRate, Endian.little);
  bytes.add(b5.buffer.asUint8List());
  final b6 = ByteData(4)..setUint32(0, sampleRate * 2, Endian.little);
  bytes.add(b6.buffer.asUint8List());
  final b7 = ByteData(2)..setUint16(0, 2, Endian.little);
  bytes.add(b7.buffer.asUint8List());
  final b8 = ByteData(2)..setUint16(0, 16, Endian.little);
  bytes.add(b8.buffer.asUint8List());

  bytes.add('data'.codeUnits);
  final b9 = ByteData(4)..setUint32(0, dataSize, Endian.little);
  bytes.add(b9.buffer.asUint8List());
}
