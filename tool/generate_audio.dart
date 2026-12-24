import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generates original synthesized 16-bit mono PCM WAV sound effects for GO TIRE.
void main() {
  final outDir = Directory('assets/audio')..createSync(recursive: true);
  const sampleRate = 22050;

  _writeWav(
    '${outDir.path}/launch.wav',
    sampleRate,
    _sweep(sampleRate, 0.36, 140, 520, 0.72, noiseMix: 0.18),
  );
  _writeWav(
    '${outDir.path}/roll.wav',
    sampleRate,
    _rollLoop(sampleRate, 0.6),
  );
  _writeWav(
    '${outDir.path}/small_hit.wav',
    sampleRate,
    _sweep(sampleRate, 0.14, 340, 95, 0.65, noiseMix: 0.45),
  );
  _writeWav(
    '${outDir.path}/big_hit.wav',
    sampleRate,
    _sweep(sampleRate, 0.28, 190, 48, 0.88, noiseMix: 0.55),
  );
  _writeWav(
    '${outDir.path}/coin.wav',
    sampleRate,
    _arpeggio(sampleRate, [988, 1319], 0.085, 0.55),
  );
  _writeWav(
    '${outDir.path}/merge.wav',
    sampleRate,
    _arpeggio(sampleRate, [523, 659, 784, 1047], 0.08, 0.62),
  );
  _writeWav(
    '${outDir.path}/button.wav',
    sampleRate,
    _sweep(sampleRate, 0.065, 520, 740, 0.35),
  );
  _writeWav(
    '${outDir.path}/record.wav',
    sampleRate,
    _arpeggio(sampleRate, [523, 659, 784, 1047, 1319], 0.11, 0.68),
  );

  stdout.writeln('Generated 8 WAV files in assets/audio/.');
}

List<double> _sweep(
  int sr,
  double duration,
  double startFreq,
  double endFreq,
  double volume, {
  double noiseMix = 0.0,
}) {
  final rng = math.Random(7);
  final count = (sr * duration).round();
  final out = List<double>.filled(count, 0.0);
  double phase = 0.0;
  for (int i = 0; i < count; i++) {
    final t = i / count;
    final freq = startFreq + (endFreq - startFreq) * t;
    phase += (2 * math.pi * freq) / sr;
    final env = math.pow(1.0 - t, 1.5).toDouble();
    final tone = math.sin(phase);
    final noise = (rng.nextDouble() * 2 - 1);
    out[i] = ((tone * (1.0 - noiseMix)) + (noise * noiseMix)) * env * volume;
  }
  return out;
}

List<double> _arpeggio(int sr, List<double> freqs, double noteDur, double vol) {
  final samples = <double>[];
  for (final f in freqs) {
    final count = (sr * noteDur).round();
    for (int i = 0; i < count; i++) {
      final t = i / count;
      final env = math.sin(math.pi * math.min(1.0, t * 4)) * (1.0 - t * 0.65);
      final s = math.sin(2 * math.pi * f * (i / sr)) +
          0.25 * math.sin(4 * math.pi * f * (i / sr));
      samples.add(s * 0.8 * env * vol);
    }
  }
  return samples;
}

List<double> _rollLoop(int sr, double duration) {
  final rng = math.Random(19);
  final count = (sr * duration).round();
  final out = List<double>.filled(count, 0.0);
  double lp = 0.0;
  for (int i = 0; i < count; i++) {
    final t = i / count;
    final n = rng.nextDouble() * 2 - 1;
    lp = lp * 0.92 + n * 0.08;
    final hum = 0.08 * math.sin(2 * math.pi * 62 * (i / sr));
    final fade = 0.85 + 0.15 * math.sin(2 * math.pi * 2 * t);
    out[i] = (lp * 0.65 + hum) * fade;
  }
  return out;
}

void _writeWav(String path, int sampleRate, List<double> samples) {
  final dataSize = samples.length * 2;
  final bytes = ByteData(44 + dataSize);

  void writeStr(int offset, String s) {
    for (int i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeStr(0, 'RIFF');
  bytes.setUint32(4, 36 + dataSize, Endian.little);
  writeStr(8, 'WAVE');
  writeStr(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  writeStr(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);

  for (int i = 0; i < samples.length; i++) {
    final pcm = (samples[i].clamp(-1.0, 1.0) * 32767.0).round();
    bytes.setInt16(44 + i * 2, pcm, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}
