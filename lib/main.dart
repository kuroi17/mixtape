import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/background_handler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/playback_queue.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:path/path.dart' as p;

const _bundledDemoTracks = <AudioTrack>[
  AudioTrack(
    id: 'demo_midnight_tape',
    sourcePath: 'assets/demo_tracks/midnight_tape_loop.ogg',
    title: 'Midnight Tape Loop',
    artist: 'Mixtape CC0 Demo',
    album: 'Factory Demos',
    format: 'OGG',
    isAsset: true,
    isDemo: true,
  ),
  AudioTrack(
    id: 'demo_y2k_skyline',
    sourcePath: 'assets/demo_tracks/y2k_skyline.ogg',
    title: 'Y2K Skyline',
    artist: 'Mixtape CC0 Demo',
    album: 'Factory Demos',
    format: 'OGG',
    isAsset: true,
    isDemo: true,
  ),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final engine = AudioEngine();
  await engine.init();
  final audioHandler = await initMixtapeAudioService(engine);
  await engine.setQueue(_bundledDemoTracks, startIndex: 0, autoPlay: false);

  runApp(
    ProviderScope(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const MixtapePhase1App(),
    ),
  );
}

class MixtapePhase1App extends StatelessWidget {
  const MixtapePhase1App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mixtape — Phase 1 Audio Engine Console',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E78C7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const Phase1EngineConsole(),
    );
  }
}

/// Phase 1 bare-metal engineering verification console.
/// Exercises every AudioEngine, DspProfile, Background Service, and Tactile SFX
/// behavior before Phase 2 (Library) and Phase 3+ (Shell & Medium UIs).
class Phase1EngineConsole extends ConsumerStatefulWidget {
  const Phase1EngineConsole({super.key});

  @override
  ConsumerState<Phase1EngineConsole> createState() =>
      _Phase1EngineConsoleState();
}

class _Phase1EngineConsoleState extends ConsumerState<Phase1EngineConsole>
    with WidgetsBindingObserver {
  bool _hapticsEnabled = true;
  bool _sfxEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(sfxHapticsProvider).init());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause FFT visualization polling when backgrounded; audio + DSP stay live.
    final engine = ref.read(audioEngineProvider);
    engine.setVisualizationActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _pickLocalFiles() async {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'flac', 'wav', 'ogg', 'm4a', 'aac'],
    );
    if (files.isEmpty) return;

    final engine = ref.read(audioEngineProvider);
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      final ext = p.extension(path).replaceFirst('.', '').toUpperCase();
      final track = AudioTrack(
        id: 'local_${path.hashCode}',
        sourcePath: path,
        title: p.basenameWithoutExtension(path),
        artist: 'Local File',
        album: p.basename(p.dirname(path)),
        format: ext,
      );
      await engine.addTrackToQueue(track, playNow: true);
    }
  }

  String _fmt(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 359999);
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        const PlaybackSnapshot();
    final dsp =
        ref.watch(dspStateProvider).asData?.value ??
        const DspState(profile: DspPresets.clean);
    final meter =
        ref.watch(audioMeterProvider).asData?.value ??
        AudioMeterSnapshot.zero();

    final engine = ref.read(audioEngineProvider);
    final handler = ref.read(audioHandlerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final durationMs = playback.duration.inMilliseconds.toDouble();
    final posMs = playback.position.inMilliseconds
        .toDouble()
        .clamp(0.0, durationMs > 0 ? durationMs : 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Phase 1 — Core Audio & DSP Engine'),
        actions: [
          IconButton(
            tooltip: 'Import Local Audio (MP3/FLAC/WAV/OGG/M4A)',
            onPressed: _pickLocalFiles,
            icon: const Icon(Icons.folder_open),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (playback.errorMessage != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(playback.errorMessage!),
              ),
            ),

          // Live FFT + Stereo L/R VU Meter
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 92,
                    child: CustomPaint(
                      painter: _FftPainter(meter.fftBins),
                      size: Size.infinite,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _VuBar(label: 'L', level: meter.leftLevel),
                  const SizedBox(height: 4),
                  _VuBar(label: 'R', level: meter.rightLevel),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Now Playing & Transport Controls
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    playback.currentTrack?.title ?? 'No track loaded',
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${playback.currentTrack?.artist ?? '—'} · '
                    '${playback.currentTrack?.format ?? ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Slider(
                    value: posMs,
                    max: durationMs > 0 ? durationMs : 1.0,
                    onChanged: durationMs > 0
                        ? (v) => handler.seek(Duration(milliseconds: v.round()))
                        : null,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(playback.position)),
                      Text(_fmt(playback.duration)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: 'Shuffle',
                        color: playback.shuffleEnabled
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          engine.setShuffle(!playback.shuffleEnabled);
                        },
                        icon: const Icon(Icons.shuffle),
                      ),
                      IconButton(
                        tooltip: 'Previous',
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          unawaited(handler.skipToPrevious());
                        },
                        icon: const Icon(Icons.skip_previous, size: 30),
                      ),
                      FilledButton(
                        onPressed: () {
                          tactile.trigger(TactileEvent.heavySwitch);
                          if (playback.isPlaying) {
                            unawaited(handler.pause());
                          } else {
                            unawaited(handler.play());
                          }
                        },
                        child: Icon(
                          playback.isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 28,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          unawaited(handler.skipToNext());
                        },
                        icon: const Icon(Icons.skip_next, size: 30),
                      ),
                      IconButton(
                        tooltip: 'Repeat: ${playback.repeatMode.name}',
                        color: playback.repeatMode != QueueRepeatMode.off
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          engine.cycleRepeatMode();
                        },
                        icon: Icon(
                          playback.repeatMode == QueueRepeatMode.one
                              ? Icons.repeat_one
                              : Icons.repeat,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.volume_up, size: 18),
                      Expanded(
                        child: Slider(
                          value: playback.volume,
                          onChanged: engine.setVolume,
                        ),
                      ),
                      Text('${(playback.volume * 100).round()}%'),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.speed, size: 18),
                      Expanded(
                        child: Slider(
                          min: 0.75,
                          max: 1.5,
                          divisions: 15,
                          value: playback.speed.clamp(0.75, 1.5),
                          onChanged: engine.setPlaybackSpeed,
                        ),
                      ),
                      Text('${playback.speed.toStringAsFixed(2)}x'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Real-Time DSP Preset Switcher (Zero Interruption)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Real-Time Medium DSP',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Row(
                        children: [
                          const Text('Bypass'),
                          Switch(
                            value: dsp.bypassEnabled,
                            onChanged: (v) {
                              tactile.trigger(TactileEvent.click);
                              engine.setBypass(v);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in DspPresets.all)
                        ChoiceChip(
                          label: Text(preset.name),
                          selected: dsp.profile.id == preset.id,
                          onSelected: (_) {
                            tactile.trigger(TactileEvent.dialDetent);
                            engine.applyDspProfile(preset);
                          },
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  _LabeledSlider(
                    label: 'Bass EQ',
                    value: dsp.profile.eqBassGain,
                    min: 0.3,
                    max: 2.2,
                    display: '${dsp.profile.eqBassGain.toStringAsFixed(2)}x',
                    onChanged: (v) => engine.updateLiveDsp(
                      (p) => p.copyWith(eqEnabled: true, eqBassGain: v),
                    ),
                  ),
                  _LabeledSlider(
                    label: 'Mid EQ',
                    value: dsp.profile.eqMidGain,
                    min: 0.3,
                    max: 2.2,
                    display: '${dsp.profile.eqMidGain.toStringAsFixed(2)}x',
                    onChanged: (v) => engine.updateLiveDsp(
                      (p) => p.copyWith(eqEnabled: true, eqMidGain: v),
                    ),
                  ),
                  _LabeledSlider(
                    label: 'Treble EQ',
                    value: dsp.profile.eqTrebleGain,
                    min: 0.3,
                    max: 2.2,
                    display: '${dsp.profile.eqTrebleGain.toStringAsFixed(2)}x',
                    onChanged: (v) => engine.updateLiveDsp(
                      (p) => p.copyWith(eqEnabled: true, eqTrebleGain: v),
                    ),
                  ),
                  _LabeledSlider(
                    label: 'Ambient Texture',
                    value: dsp.ambientMasterScale,
                    min: 0.0,
                    max: 1.5,
                    display: '${(dsp.ambientMasterScale * 100).round()}%',
                    onChanged: engine.setAmbientMasterScale,
                  ),
                  _LabeledSlider(
                    label: 'Key Shift',
                    value: dsp.profile.pitchShiftSemitones,
                    min: -4.0,
                    max: 4.0,
                    divisions: 8,
                    display:
                        '${dsp.profile.pitchShiftSemitones >= 0 ? '+' : ''}'
                        '${dsp.profile.pitchShiftSemitones.round()} st',
                    onChanged: (v) => engine.updateLiveDsp(
                      (p) => p.copyWith(pitchShiftSemitones: v),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Bus 3 Tactile SFX + Haptics Test Pad
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bus 3 Mechanical SFX & Haptics',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('SFX'),
                          value: _sfxEnabled,
                          onChanged: (v) {
                            tactile.sfxEnabled = v;
                            setState(() => _sfxEnabled = v);
                          },
                        ),
                      ),
                      Expanded(
                        child: SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Haptics'),
                          value: _hapticsEnabled,
                          onChanged: (v) {
                            tactile.hapticsEnabled = v;
                            setState(() => _hapticsEnabled = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ev in TactileEvent.values)
                        OutlinedButton(
                          onPressed: () => tactile.trigger(ev),
                          child: Text(ev.name),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Queue List
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text('Queue (${playback.queue.length})'),
                  trailing: TextButton.icon(
                    onPressed: _pickLocalFiles,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Local Audio'),
                  ),
                ),
                for (var i = 0; i < playback.queue.length; i++)
                  ListTile(
                    dense: true,
                    selected: i == playback.currentIndex,
                    leading: Icon(
                      i == playback.currentIndex
                          ? Icons.equalizer
                          : Icons.music_note,
                    ),
                    title: Text(playback.queue[i].title),
                    subtitle: Text(
                      '${playback.queue[i].artist} · ${playback.queue[i].format}',
                    ),
                    onTap: () {
                      tactile.trigger(TactileEvent.click);
                      unawaited(handler.skipToQueueItem(i));
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 96, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(display, textAlign: TextAlign.right),
        ),
      ],
    );
  }
}

class _VuBar extends StatelessWidget {
  const _VuBar({required this.label, required this.level});

  final String label;
  final double level;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 16, child: Text(label)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: level.clamp(0.0, 1.0),
              minHeight: 8,
            ),
          ),
        ),
      ],
    );
  }
}

class _FftPainter extends CustomPainter {
  _FftPainter(this.bins);

  final List<double> bins;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF0E151D);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      bg,
    );
    if (bins.isEmpty) return;
    final barW = size.width / bins.length;
    final paint = Paint()..color = const Color(0xFF4CC3FF);
    for (var i = 0; i < bins.length; i++) {
      final h = (bins[i] * (size.height - 8)).clamp(2.0, size.height - 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * barW + 1,
            size.height - h - 4,
            (barW - 2).clamp(1.0, barW),
            h,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FftPainter oldDelegate) => true;
}
