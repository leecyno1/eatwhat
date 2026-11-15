// Synthesizes the four taste-selection sound effects as small 16-bit mono
// WAVs. Run: dart run tool/synthesize_taste_sounds.dart
//
// The palette is deliberately 简洁大方: soft marimba pop on select, a bright
// two-note chime for golden rares, a muted low thud on reject, and a barely
// there tick on grab. No harsh transients — every voice has a short attack
// ramp and an exponential decay so nothing clicks or blares.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sampleRate = 22050;

void main() {
  final outDir = Directory('assets/sounds')..createSync(recursive: true);

  // Select: a warm marimba-ish pop (C5 fundamental + soft octave).
  _write(
    '${outDir.path}/taste_select.wav',
    _voice(
      duration: 0.20,
      partials: const [
        _Partial(523.25, 1.0, 9.0),
        _Partial(1046.5, 0.28, 13.0),
        _Partial(1567.98, 0.10, 18.0),
      ],
      peak: 0.34,
      attack: 0.004,
      pitchDrop: 0.012,
    ),
  );

  // Golden: a bright two-note bell chime (E6 then A6), celebratory but soft.
  _write(
    '${outDir.path}/taste_golden.wav',
    _chime(
      duration: 0.62,
      notes: const [
        _Note(1318.51, 0.0, 8.0),
        _Note(1760.0, 0.09, 7.0),
      ],
      peak: 0.30,
    ),
  );

  // Reject: a muted low thud, downward pitch, quick decay.
  _write(
    '${outDir.path}/taste_reject.wav',
    _voice(
      duration: 0.18,
      partials: const [
        _Partial(174.61, 1.0, 16.0),
        _Partial(87.31, 0.5, 18.0),
      ],
      peak: 0.30,
      attack: 0.003,
      pitchDrop: 0.10,
    ),
  );

  // Grab: a barely-there soft tick.
  _write(
    '${outDir.path}/taste_grab.wav',
    _voice(
      duration: 0.07,
      partials: const [
        _Partial(392.0, 1.0, 34.0),
        _Partial(784.0, 0.18, 40.0),
      ],
      peak: 0.16,
      attack: 0.002,
    ),
  );

  stdout.writeln('Wrote 4 taste sounds to ${outDir.path}');
}

class _Partial {
  const _Partial(this.freq, this.amp, this.decay);
  final double freq;
  final double amp;
  final double decay;
}

class _Note {
  const _Note(this.freq, this.start, this.decay);
  final double freq;
  final double start;
  final double decay;
}

/// A single plucked voice: summed decaying partials with a short attack ramp
/// and an optional gentle downward pitch glide.
Float64List _voice({
  required double duration,
  required List<_Partial> partials,
  required double peak,
  required double attack,
  double pitchDrop = 0,
}) {
  final n = (duration * sampleRate).round();
  final samples = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final glide = 1.0 - pitchDrop * (t / duration);
    var s = 0.0;
    for (final p in partials) {
      s += p.amp *
          math.exp(-p.decay * t) *
          math.sin(2 * math.pi * p.freq * glide * t);
    }
    final attackEnv = attack <= 0 ? 1.0 : math.min(1.0, t / attack);
    samples[i] = s * attackEnv * peak;
  }
  return _normalize(samples, peak);
}

/// A small bell chime: each note is a fundamental plus inharmonic-ish bell
/// partials, started at its own offset and ringing out exponentially.
Float64List _chime({
  required double duration,
  required List<_Note> notes,
  required double peak,
}) {
  final n = (duration * sampleRate).round();
  final samples = Float64List(n);
  for (final note in notes) {
    final offset = (note.start * sampleRate).round();
    final bellPartials = [
      _Partial(note.freq, 1.0, note.decay),
      _Partial(note.freq * 2.0, 0.35, note.decay * 1.4),
      _Partial(note.freq * 2.76, 0.18, note.decay * 1.8),
    ];
    for (var i = offset; i < n; i++) {
      final t = (i - offset) / sampleRate;
      var s = 0.0;
      for (final p in bellPartials) {
        s +=
            p.amp * math.exp(-p.decay * t) * math.sin(2 * math.pi * p.freq * t);
      }
      final attackEnv = math.min(1.0, t / 0.004);
      samples[i] += s * attackEnv;
    }
  }
  return _normalize(samples, peak);
}

Float64List _normalize(Float64List samples, double peak) {
  var maxAbs = 0.0;
  for (final s in samples) {
    maxAbs = math.max(maxAbs, s.abs());
  }
  if (maxAbs <= 0) return samples;
  final gain = peak / maxAbs;
  final out = Float64List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    out[i] = samples[i] * gain;
  }
  return out;
}

void _write(String path, Float64List samples) {
  final data = ByteData(samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    final clamped = samples[i].clamp(-1.0, 1.0);
    data.setInt16(i * 2, (clamped * 32767).round(), Endian.little);
  }
  final bytes = data.buffer.asUint8List();
  final header = ByteData(44);
  void str(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      header.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  header.setUint32(4, 36 + bytes.length, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  header
    ..setUint32(16, 16, Endian.little) // fmt chunk size
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2, Endian.little) // byte rate
    ..setUint16(32, 2, Endian.little) // block align
    ..setUint16(34, 16, Endian.little); // bits per sample
  str(36, 'data');
  header.setUint32(40, bytes.length, Endian.little);

  File(path).writeAsBytesSync([...header.buffer.asUint8List(), ...bytes]);
  stdout.writeln('  $path  (${bytes.length} bytes, '
      '${(samples.length / sampleRate).toStringAsFixed(2)}s)');
}
