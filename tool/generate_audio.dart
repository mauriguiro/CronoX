// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int _sampleRate = 44100;

void main() {
  final dir = Directory('assets/audio');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }

  // 0. Doble Pulso Pro (Recomendado) — ~0.46s
  // Dos tonos musicales potentes y sostenidos (Do6 -> Sol6) con armónicos cálidos y alta presencia.
  final doublePulse = _buildSequence([
    _ToneSegment(
      durationSec: 0.145,
      freqs: [523.25, 1046.50, 2093.00, 3139.50],
      weights: [0.30, 1.00, 0.45, 0.22],
      attackSec: 0.006,
      releaseSec: 0.025,
      drive: 1.55,
    ),
    _SilenceSegment(0.065),
    _ToneSegment(
      durationSec: 0.235,
      freqs: [783.99, 1567.98, 3135.96, 2351.97],
      weights: [0.35, 1.00, 0.42, 0.25],
      attackSec: 0.006,
      releaseSec: 0.055,
      drive: 1.65,
    ),
  ]);
  _saveNormalizedWav('assets/audio/sound_double_beep.wav', doublePulse);

  // 1. Campana Deportiva — ~0.62s
  // Doble campanada armónica brillante y resonante (Mi6 -> Si6), clara y agradable.
  final chime = _generateDualBell(
    totalDurationSec: 0.62,
    hit1Freq: 1318.51, // E6
    hit2Freq: 1975.53, // B6
    hit2DelaySec: 0.135,
  );
  _saveNormalizedWav('assets/audio/sound_chime.wav', chime);

  // 2. Bip Digital Potente — ~0.44s
  // Dos pulsos digitales firmes y llenos estilo cronómetro profesional (1500 Hz con armónicos impares).
  final digital = _buildSequence([
    _ToneSegment(
      durationSec: 0.150,
      freqs: [750.0, 1500.0, 3000.0, 4500.0],
      weights: [0.22, 1.00, 0.28, 0.30],
      attackSec: 0.005,
      releaseSec: 0.020,
      drive: 1.85,
    ),
    _SilenceSegment(0.065),
    _ToneSegment(
      durationSec: 0.215,
      freqs: [750.0, 1500.0, 3000.0, 4500.0],
      weights: [0.22, 1.00, 0.28, 0.30],
      attackSec: 0.005,
      releaseSec: 0.035,
      drive: 1.90,
    ),
  ]);
  _saveNormalizedWav('assets/audio/sound_digital.wav', digital);

  // 3. Alerta Triple (Máxima Potencia) — ~0.58s
  // Tres pulsos ascendentes (Si5 -> Mi6 -> Si6) imposibles de pasar por alto.
  final tripleAlert = _buildSequence([
    _ToneSegment(
      durationSec: 0.115,
      freqs: [493.88, 987.77, 1975.53, 2963.30],
      weights: [0.28, 1.00, 0.48, 0.28],
      attackSec: 0.005,
      releaseSec: 0.018,
      drive: 1.80,
    ),
    _SilenceSegment(0.045),
    _ToneSegment(
      durationSec: 0.115,
      freqs: [659.25, 1318.51, 2637.02, 3955.53],
      weights: [0.28, 1.00, 0.48, 0.25],
      attackSec: 0.005,
      releaseSec: 0.018,
      drive: 1.85,
    ),
    _SilenceSegment(0.045),
    _ToneSegment(
      durationSec: 0.250,
      freqs: [987.77, 1975.53, 2963.30, 3951.06],
      weights: [0.40, 1.00, 0.40, 0.22],
      attackSec: 0.005,
      releaseSec: 0.055,
      drive: 1.95,
    ),
  ]);
  _saveNormalizedWav('assets/audio/sound_triple_alert.wav', tripleAlert);

  // 4. Bip de proximidad de cuenta regresiva (5..4..3..2) — ~0.22s
  // Pulso claro, sostenido y bien audible sin superponerse con el ritmo de 1 segundo.
  final countdownBeep = _buildSequence([
    _ToneSegment(
      durationSec: 0.215,
      freqs: [587.33, 1174.66, 2349.32, 3523.98],
      weights: [0.25, 1.00, 0.42, 0.20],
      attackSec: 0.005,
      releaseSec: 0.040,
      drive: 1.70,
    ),
  ]);
  _saveNormalizedWav('assets/audio/beep_countdown.wav', countdownBeep);

  // 5. Alerta larga de finalización (cuenta regresiva llega a 0) — ~1.05s
  // Acorde brillante sostenido con presencia y potencia clara.
  final longBeep = _generateFinishChord(durationSec: 1.05);
  _saveNormalizedWav('assets/audio/beep_long.wav', longBeep);

  // Mantener beep_short.wav sincronizado con el sonido principal recomendado
  File('assets/audio/sound_double_beep.wav').copySync('assets/audio/beep_short.wav');

  print('All audio files generated successfully!');
}

abstract class _AudioSegment {}

class _SilenceSegment extends _AudioSegment {
  final double durationSec;
  _SilenceSegment(this.durationSec);
}

class _ToneSegment extends _AudioSegment {
  final double durationSec;
  final List<double> freqs;
  final List<double> weights;
  final double attackSec;
  final double releaseSec;
  final double drive;

  _ToneSegment({
    required this.durationSec,
    required this.freqs,
    required this.weights,
    this.attackSec = 0.006,
    this.releaseSec = 0.03,
    this.drive = 1.6,
  });
}

List<double> _buildSequence(List<_AudioSegment> segments) {
  final samples = <double>[];
  // Pequeño silencio inicial (8ms) para evitar clicks de arranque del hardware Android
  final leadIn = (_sampleRate * 0.008).toInt();
  for (int i = 0; i < leadIn; i++) {
    samples.add(0.0);
  }

  for (final seg in segments) {
    if (seg is _SilenceSegment) {
      final count = (_sampleRate * seg.durationSec).toInt();
      for (int i = 0; i < count; i++) {
        samples.add(0.0);
      }
    } else if (seg is _ToneSegment) {
      final count = (_sampleRate * seg.durationSec).toInt();
      final attackSamples = max(1, (_sampleRate * seg.attackSec).toInt());
      final releaseSamples = max(1, (_sampleRate * seg.releaseSec).toInt());
      final weightSum = seg.weights.fold<double>(0.0, (a, b) => a + b);

      for (int i = 0; i < count; i++) {
        final t = i / _sampleRate;
        double env = 1.0;
        if (i < attackSamples) {
          env = sin((pi / 2.0) * (i / attackSamples));
        } else if (i > count - releaseSamples) {
          final rem = (count - i) / releaseSamples;
          env = sin((pi / 2.0) * rem.clamp(0.0, 1.0));
        } else {
          // Ligera caída controlada para sonar natural pero manteniendo alta energía sostenida
          final sustainProgress = (i - attackSamples) / max(1, count - attackSamples - releaseSamples);
          env = 1.0 - (0.12 * sustainProgress);
        }

        double raw = 0.0;
        for (int j = 0; j < seg.freqs.length; j++) {
          raw += seg.weights[j] * sin(2.0 * pi * seg.freqs[j] * t);
        }
        raw /= weightSum;

        // Soft saturation para aumentar volumen percibido (RMS) sin distorsión áspera
        final shaped = _tanh(raw * seg.drive) / _tanh(seg.drive);
        samples.add(shaped * env);
      }
    }
  }

  return samples;
}

List<double> _generateDualBell({
  required double totalDurationSec,
  required double hit1Freq,
  required double hit2Freq,
  required double hit2DelaySec,
}) {
  final leadIn = (_sampleRate * 0.008).toInt();
  final totalSamples = leadIn + (_sampleRate * totalDurationSec).toInt();
  final samples = List<double>.filled(totalSamples, 0.0);

  void addBellHit(double startSec, double baseFreq, double gain) {
    final startIdx = leadIn + (_sampleRate * startSec).toInt();
    // Parciales armónicos y de campana cálida
    final partials = [
      (baseFreq * 0.5, 0.35, 3.2),  // cuerpo de octava grave
      (baseFreq * 1.0, 1.00, 3.6),  // fundamental brillante
      (baseFreq * 2.0, 0.50, 5.5),  // octava superior
      (baseFreq * 2.756, 0.22, 8.5), // parcial metálico clásico de campana
      (baseFreq * 3.0, 0.25, 7.0),  // brillo armónico
    ];
    final attackSamples = (_sampleRate * 0.004).toInt();

    for (int i = startIdx; i < totalSamples; i++) {
      final localIdx = i - startIdx;
      final t = localIdx / _sampleRate;
      final attack = localIdx < attackSamples ? (localIdx / attackSamples) : 1.0;

      double sum = 0.0;
      for (final (f, w, decay) in partials) {
        sum += w * exp(-decay * t) * sin(2.0 * pi * f * t);
      }
      sum /= 2.32;
      // Suave fade-out al final del archivo
      final tailSamples = (_sampleRate * 0.04).toInt();
      double tailEnv = 1.0;
      if (i > totalSamples - tailSamples) {
        tailEnv = (totalSamples - i) / tailSamples;
      }
      samples[i] += gain * attack * tailEnv * sum;
    }
  }

  addBellHit(0.0, hit1Freq, 0.85);
  addBellHit(hit2DelaySec, hit2Freq, 1.0);

  // Compresión suave para levantar el cuerpo sin perder claridad cristalina de campana
  for (int i = 0; i < samples.length; i++) {
    samples[i] = _tanh(samples[i] * 1.55);
  }
  return samples;
}

List<double> _generateFinishChord({required double durationSec}) {
  final leadIn = (_sampleRate * 0.008).toInt();
  final bodySamples = (_sampleRate * durationSec).toInt();
  final totalSamples = leadIn + bodySamples;
  final samples = List<double>.filled(totalSamples, 0.0);

  // Acorde brillante Do mayor (C5 + C6 + E6 + G6 + C7) con ataque rápido y sustain potente
  final freqs = [523.25, 1046.50, 1318.51, 1567.98, 2093.00];
  final weights = [0.40, 0.90, 0.70, 0.65, 0.35];
  final weightSum = weights.fold<double>(0.0, (a, b) => a + b);

  final attackSamples = (_sampleRate * 0.010).toInt();
  final releaseSamples = (_sampleRate * 0.180).toInt();

  for (int i = 0; i < bodySamples; i++) {
    final t = i / _sampleRate;
    double env = 1.0;
    if (i < attackSamples) {
      env = sin((pi / 2.0) * (i / attackSamples));
    } else if (i > bodySamples - releaseSamples) {
      final rem = (bodySamples - i) / releaseSamples;
      env = sin((pi / 2.0) * rem.clamp(0.0, 1.0));
    } else {
      final p = (i - attackSamples) / max(1, bodySamples - attackSamples - releaseSamples);
      env = 1.0 - 0.18 * p;
    }

    // Sutil modulación de amplitud (tremolo suave) para que destaque aún más al finalizar
    final shimmer = 0.92 + 0.08 * sin(2.0 * pi * 9.0 * t);

    double raw = 0.0;
    for (int j = 0; j < freqs.length; j++) {
      raw += weights[j] * sin(2.0 * pi * freqs[j] * t);
    }
    raw /= weightSum;

    samples[leadIn + i] = _tanh(raw * 1.75) * env * shimmer;
  }

  return samples;
}

double _tanh(double x) {
  final e2x = exp(2.0 * x.clamp(-10.0, 10.0));
  return (e2x - 1.0) / (e2x + 1.0);
}

void _saveNormalizedWav(String path, List<double> samples) {
  double maxAbs = 0.0;
  for (final s in samples) {
    final a = s.abs();
    if (a > maxAbs) maxAbs = a;
  }
  final scale = maxAbs > 0 ? (31800.0 / maxAbs) : 1.0;

  double sumSq = 0.0;
  final numSamples = samples.length;
  final dataSize = numSamples * 2;
  final fileSize = 36 + dataSize;

  final bytes = BytesBuilder();
  _writeWavHeader(bytes, fileSize, dataSize, _sampleRate);

  for (int i = 0; i < numSamples; i++) {
    final val = (samples[i] * scale).round().clamp(-32768, 32767);
    final norm = val / 32768.0;
    sumSq += norm * norm;
    final sampleData = ByteData(2)..setInt16(0, val, Endian.little);
    bytes.add(sampleData.buffer.asUint8List());
  }

  File(path).writeAsBytesSync(bytes.toBytes());
  final rms = sqrt(sumSq / max(1, numSamples));
  final rmsDb = rms > 0 ? (20.0 * log(rms) / ln10) : -99.0;
  final durationMs = (numSamples / _sampleRate * 1000).round();
  print('Generated $path (${durationMs}ms, RMS: ${rmsDb.toStringAsFixed(1)} dBFS)');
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
