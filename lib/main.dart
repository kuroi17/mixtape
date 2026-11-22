import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MixtapeSmokeApp()));
}

class MixtapeSmokeApp extends StatelessWidget {
  const MixtapeSmokeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mixtape — Phase 0 Verification',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E78C7),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const Phase0SmokeScreen(),
    );
  }
}

/// Phase 0 verification spike:
/// Verifies flutter_soloud native init, 3-bus routing (Music / Texture / SFX),
/// live Biquad low-pass DSP toggle, and real-time FFT output on Android.
class Phase0SmokeScreen extends StatefulWidget {
  const Phase0SmokeScreen({super.key});

  @override
  State<Phase0SmokeScreen> createState() => _Phase0SmokeScreenState();
}

class _Phase0SmokeScreenState extends State<Phase0SmokeScreen> {
  String _status = 'Initializing SoLoud engine...';
  bool _ready = false;
  bool _playing = false;
  bool _biquadActive = false;
  bool _crackleActive = false;
  double _cutoffHz = 950.0;

  Bus? _musicBus;
  Bus? _textureBus;
  Bus? _sfxBus;

  AudioSource? _demoSource;
  AudioSource? _crackleSource;
  AudioSource? _clickSource;

  SoundHandle? _demoHandle;
  SoundHandle? _crackleHandle;

  StreamSubscription<AudioVisualizationData>? _fftSub;
  Float32List _fftBins = Float32List(32);

  @override
  void initState() {
    super.initState();
    unawaited(_initEngine());
  }

  Future<void> _initEngine() async {
    try {
      final soloud = SoLoud.instance;
      if (!soloud.isInitialized) {
        await soloud.init();
      }

      _musicBus = soloud.createMixingBus(name: 'music')..playOnEngine();
      _textureBus = soloud.createMixingBus(name: 'texture')..playOnEngine();
      _sfxBus = soloud.createMixingBus(name: 'sfx')..playOnEngine();

      _musicBus!.setVisualizationEnabled(
        true,
        windowSize: 256,
        kind: VisualizationKind.fft,
      );

      _fftSub = _musicBus!.audioVisualizationEvents.listen((data) {
        final fft = data.fftData;
        if (fft == null || fft.isEmpty || !mounted) return;
        final bins = Float32List(32);
        final step = (fft.length / bins.length).floor().clamp(1, fft.length);
        for (var i = 0; i < bins.length; i++) {
          final idx = (i * step).clamp(0, fft.length - 1);
          bins[i] = fft[idx].clamp(0.0, 1.0);
        }
        setState(() => _fftBins = bins);
      });

      _demoSource = await soloud.loadAsset(
        'assets/demo_tracks/midnight_tape_loop.ogg',
      );
      _crackleSource = await soloud.loadAsset(
        'assets/textures/vinyl_crackle.ogg',
      );
      _clickSource = await soloud.loadAsset('assets/sfx/click.wav');

      if (!mounted) return;
      setState(() {
        _ready = true;
        _status = 'SoLoud 3-Bus DSP Engine Ready';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Init error: $e');
    }
  }

  void _playSfxClick() {
    unawaited(HapticFeedback.lightImpact());
    if (_sfxBus != null && _clickSource != null) {
      _sfxBus!.play(_clickSource!, volume: 0.7);
    }
  }

  void _togglePlay() {
    if (!_ready || _musicBus == null || _demoSource == null) return;
    _playSfxClick();

    final soloud = SoLoud.instance;
    if (_demoHandle == null || !soloud.getIsValidVoiceHandle(_demoHandle!)) {
      _demoHandle = _musicBus!.play(_demoSource!, looping: true);
      if (_crackleActive) {
        _syncCrackle(true);
      }
      setState(() {
        _playing = true;
        _status = 'Playing: Midnight Tape Loop (CC0 Demo)';
      });
      return;
    }

    final willPause = _playing;
    soloud.setPause(_demoHandle!, willPause);
    _syncCrackle(!willPause && _crackleActive);
    setState(() {
      _playing = !willPause;
      _status = _playing ? 'Playing: Midnight Tape Loop' : 'Paused';
    });
  }

  void _syncCrackle(bool shouldPlay) {
    final soloud = SoLoud.instance;
    if (shouldPlay && _textureBus != null && _crackleSource != null) {
      if (_crackleHandle == null ||
          !soloud.getIsValidVoiceHandle(_crackleHandle!)) {
        _crackleHandle = _textureBus!.play(
          _crackleSource!,
          volume: 0.25,
          looping: true,
        );
      } else {
        soloud.setPause(_crackleHandle!, false);
      }
    } else if (_crackleHandle != null &&
        soloud.getIsValidVoiceHandle(_crackleHandle!)) {
      soloud.setPause(_crackleHandle!, true);
    }
  }

  void _toggleBiquad(bool enable) {
    if (_musicBus == null) return;
    _playSfxClick();
    final filter = _musicBus!.filters.biquadFilter;
    if (enable) {
      if (!filter.isActive) {
        filter.activate();
      }
      filter.type().value = 0.0; // Low-pass
      filter.frequency().value = _cutoffHz;
      filter.resonance().value = 1.8;
    } else {
      if (filter.isActive) {
        filter.deactivate();
      }
    }
    setState(() => _biquadActive = enable);
  }

  void _updateCutoff(double hz) {
    setState(() => _cutoffHz = hz);
    if (_biquadActive && _musicBus != null) {
      _musicBus!.filters.biquadFilter.frequency().value = hz;
    }
  }

  void _toggleCrackle(bool enable) {
    _playSfxClick();
    setState(() => _crackleActive = enable);
    _syncCrackle(enable && _playing);
  }

  @override
  void dispose() {
    unawaited(_fftSub?.cancel());
    final soloud = SoLoud.instance;
    if (soloud.isInitialized) {
      if (_demoHandle != null) unawaited(soloud.stop(_demoHandle!));
      if (_crackleHandle != null) unawaited(soloud.stop(_crackleHandle!));
      _musicBus?.dispose();
      _textureBus?.dispose();
      _sfxBus?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mixtape — Phase 0 Audio Smoke Test')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_status, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Container(
                height: 120,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF101820),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: CustomPaint(
                  painter: _FftBarPainter(_fftBins),
                  size: Size.infinite,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _ready ? _togglePlay : null,
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                label: Text(_playing ? 'Pause Demo Track' : 'Play Demo Track'),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Real-Time Biquad Low-Pass DSP'),
                subtitle: Text('Cutoff: ${_cutoffHz.round()} Hz'),
                value: _biquadActive,
                onChanged: _ready ? _toggleBiquad : null,
              ),
              Slider(
                min: 250,
                max: 8000,
                value: _cutoffHz,
                onChanged: _ready && _biquadActive ? _updateCutoff : null,
              ),
              SwitchListTile(
                title: const Text('Bus 2: Vinyl Crackle Texture Loop'),
                subtitle: const Text('Synced with playback state'),
                value: _crackleActive,
                onChanged: _ready ? _toggleCrackle : null,
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: _ready ? _playSfxClick : null,
                icon: const Icon(Icons.touch_app),
                label: const Text('Test Bus 3 Dry Mechanical Click + Haptic'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FftBarPainter extends CustomPainter {
  _FftBarPainter(this.bins);

  final Float32List bins;

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty) return;
    final barWidth = size.width / bins.length;
    final paint = Paint()..color = const Color(0xFF4CC3FF);
    for (var i = 0; i < bins.length; i++) {
      final h = (bins[i] * size.height).clamp(3.0, size.height);
      final rect = Rect.fromLTWH(
        i * barWidth + 1,
        size.height - h,
        (barWidth - 2).clamp(1.0, barWidth),
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FftBarPainter oldDelegate) => true;
}
