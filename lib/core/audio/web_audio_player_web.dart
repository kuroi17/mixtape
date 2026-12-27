import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';

@JS('Audio')
extension type _JsAudioElement._(JSObject _) implements JSObject {
  external factory _JsAudioElement([String src]);

  external set crossOrigin(String? value);
  external set volume(num value);
  external set loop(bool value);
  external set playbackRate(num value);
  external set currentTime(num value);
  external num get currentTime;
  external num get duration;
  external bool get paused;
  external bool get ended;
  external set onended(JSFunction? callback);
  external JSPromise<JSAny?> play();
  external void pause();
}

extension type _JsAudioParam._(JSObject _) implements JSObject {
  external set value(num v);
}

extension type _JsAudioNode._(JSObject _) implements JSObject {
  external void connect(_JsAudioNode destination);
  external void disconnect();
}

extension type _JsBiquadFilterNode._(JSObject _) implements _JsAudioNode {
  external set type(String value);
  external _JsAudioParam get frequency;
  external _JsAudioParam get gain;
  @JS('Q')
  external _JsAudioParam get q;
}

extension type _JsGainNode._(JSObject _) implements _JsAudioNode {
  external _JsAudioParam get gain;
}

extension type _JsWaveShaperNode._(JSObject _) implements _JsAudioNode {
  external set curve(JSFloat32Array? value);
  external set oversample(String value);
}

extension type _JsDelayNode._(JSObject _) implements _JsAudioNode {
  external _JsAudioParam get delayTime;
}

extension type _JsDynamicsCompressorNode._(JSObject _) implements _JsAudioNode {
  external _JsAudioParam get threshold;
  external _JsAudioParam get knee;
  external _JsAudioParam get ratio;
  external _JsAudioParam get attack;
  external _JsAudioParam get release;
}

extension type _JsAnalyserNode._(JSObject _) implements _JsAudioNode {
  external set fftSize(int value);
  external set smoothingTimeConstant(num value);
  external int get frequencyBinCount;
  external void getByteFrequencyData(JSUint8Array array);
}

@JS('AudioContext')
extension type _JsAudioContext._(JSObject _) implements JSObject {
  external factory _JsAudioContext();

  external String get state;
  external JSPromise<JSAny?> resume();
  external _JsAudioNode get destination;
  external _JsAudioNode createMediaElementSource(_JsAudioElement element);
  external _JsBiquadFilterNode createBiquadFilter();
  external _JsGainNode createGain();
  external _JsWaveShaperNode createWaveShaper();
  external _JsDelayNode createDelay([num maxDelayTime]);
  external _JsDynamicsCompressorNode createDynamicsCompressor();
  external _JsAnalyserNode createAnalyser();
}

/// Full 3-Bus Web Audio API DSP engine via modern `dart:js_interop` so
/// Chrome/Web delivers the exact same unmistakable 10-medium sonic character,
/// ambient crackle/hiss/static loops, mechanical click SFX, and live 32-bin
/// FFT / VU levels as native SoLoud.
class PlatformWebAudioPlayer {
  _JsAudioContext? _ctx;
  _JsAudioElement? _audio;
  _JsAudioNode? _source;

  // Bus 1 DSP nodes (6-band sculpted EQ + dual HP/Biquad + saturation + parallel echo & room)
  _JsBiquadFilterNode? _highPass;
  _JsBiquadFilterNode? _eqSub;
  _JsBiquadFilterNode? _eqBass;
  _JsBiquadFilterNode? _eqLowMid;
  _JsBiquadFilterNode? _eqMid;
  _JsBiquadFilterNode? _eqPres;
  _JsBiquadFilterNode? _eqHigh;
  _JsBiquadFilterNode? _bassBoost;

  _JsBiquadFilterNode? _biquad;
  _JsGainNode? _biquadDry;
  _JsGainNode? _biquadWet;
  _JsGainNode? _biquadOut;

  _JsWaveShaperNode? _shaper;
  _JsGainNode? _shaperDry;
  _JsGainNode? _shaperWet;
  _JsGainNode? _shaperOut;

  _JsDelayNode? _echoDelay;
  _JsGainNode? _echoFeedback;
  _JsGainNode? _echoWet;

  _JsDelayNode? _roomDelay;
  _JsGainNode? _roomFeedback;
  _JsGainNode? _roomWet;

  _JsDynamicsCompressorNode? _compressor;
  _JsGainNode? _makeupGain;
  _JsGainNode? _masterGain;
  _JsAnalyserNode? _analyser;
  JSUint8Array? _jsFreqBuffer;

  // Bus 2 Ambient Texture loop
  _JsAudioElement? _ambientAudio;
  String? _activeAmbientUrl;

  // Bus 3 Mechanical SFX URL cache
  final Map<String, String> _sfxUrls = {};

  VoidCallback? _onEnded;
  DspProfile _currentProfile = DspPresets.clean;
  double _baseSpeed = 1.0;
  double _volume = 1.0;

  Timer? _wowTimer;
  double _wowPhase = 0.0;

  void init() {}

  String _resolveAssetUrl(String assetPath) {
    if (assetPath.startsWith('http://') ||
        assetPath.startsWith('https://') ||
        assetPath.startsWith('blob:')) {
      return assetPath;
    }
    return assetPath.startsWith('assets/')
        ? 'assets/$assetPath'
        : 'assets/assets/$assetPath';
  }

  void _safePlay(_JsAudioElement el, String label) {
    unawaited(
      el.play().toDart.catchError((Object e) {
        debugPrint('Web Audio $label play error: $e');
        return null;
      }),
    );
  }

  void _ensureContext() {
    if (_ctx != null) {
      if (_ctx!.state == 'suspended') {
        unawaited(
          _ctx!.resume().toDart.catchError((Object _) => null),
        );
      }
      return;
    }

    final ctx = _JsAudioContext();
    _ctx = ctx;

    _highPass = ctx.createBiquadFilter()
      ..type = 'highpass'
      ..frequency.value = 18.0
      ..q.value = 0.85;

    _eqSub = ctx.createBiquadFilter()
      ..type = 'lowshelf'
      ..frequency.value = 60.0;
    _eqBass = ctx.createBiquadFilter()
      ..type = 'peaking'
      ..frequency.value = 150.0
      ..q.value = 0.8;
    _eqLowMid = ctx.createBiquadFilter()
      ..type = 'peaking'
      ..frequency.value = 420.0
      ..q.value = 0.85;
    _eqMid = ctx.createBiquadFilter()
      ..type = 'peaking'
      ..frequency.value = 1200.0
      ..q.value = 0.85;
    _eqPres = ctx.createBiquadFilter()
      ..type = 'peaking'
      ..frequency.value = 3200.0
      ..q.value = 0.85;
    _eqHigh = ctx.createBiquadFilter()
      ..type = 'highshelf'
      ..frequency.value = 7500.0;
    _bassBoost = ctx.createBiquadFilter()
      ..type = 'lowshelf'
      ..frequency.value = 78.0;

    _biquad = ctx.createBiquadFilter()
      ..type = 'lowpass'
      ..frequency.value = 18000.0
      ..q.value = 0.7;
    _biquadDry = ctx.createGain()..gain.value = 1.0;
    _biquadWet = ctx.createGain()..gain.value = 0.0;
    _biquadOut = ctx.createGain()..gain.value = 1.0;

    _shaper = ctx.createWaveShaper()..oversample = '2x';
    _shaperDry = ctx.createGain()..gain.value = 1.0;
    _shaperWet = ctx.createGain()..gain.value = 0.0;
    _shaperOut = ctx.createGain()..gain.value = 1.0;

    _echoDelay = ctx.createDelay(1.5)..delayTime.value = 0.24;
    _echoFeedback = ctx.createGain()..gain.value = 0.0;
    _echoWet = ctx.createGain()..gain.value = 0.0;

    _roomDelay = ctx.createDelay(0.4)..delayTime.value = 0.045;
    _roomFeedback = ctx.createGain()..gain.value = 0.0;
    _roomWet = ctx.createGain()..gain.value = 0.0;

    _compressor = ctx.createDynamicsCompressor()
      ..threshold.value = -3.0
      ..knee.value = 12.0
      ..ratio.value = 4.0
      ..attack.value = 0.004
      ..release.value = 0.14;

    _makeupGain = ctx.createGain()..gain.value = 1.0;
    _masterGain = ctx.createGain()..gain.value = _volume;
    _analyser = ctx.createAnalyser()
      ..fftSize = 256
      ..smoothingTimeConstant = 0.72;
    _jsFreqBuffer = Uint8List(_analyser!.frequencyBinCount).toJS;

    // Wire DSP graph:
    // source -> EQ(low->mid->high->bassBoost) -> split(biquadDry / biquad->biquadWet) -> biquadOut
    // -> split(shaperDry / shaper->shaperWet) -> shaperOut
    // -> compressor (dry) + echoDelay -> echoFeedback -> echoDelay & echoWet -> compressor
    // -> masterGain -> analyser -> destination
    _highPass!.connect(_eqSub!);
    _eqSub!.connect(_eqBass!);
    _eqBass!.connect(_eqLowMid!);
    _eqLowMid!.connect(_eqMid!);
    _eqMid!.connect(_eqPres!);
    _eqPres!.connect(_eqHigh!);
    _eqHigh!.connect(_bassBoost!);

    _bassBoost!.connect(_biquadDry!);
    _bassBoost!.connect(_biquad!);
    _biquad!.connect(_biquadWet!);
    _biquadDry!.connect(_biquadOut!);
    _biquadWet!.connect(_biquadOut!);

    _biquadOut!.connect(_shaperDry!);
    _biquadOut!.connect(_shaper!);
    _shaper!.connect(_shaperWet!);
    _shaperDry!.connect(_shaperOut!);
    _shaperWet!.connect(_shaperOut!);

    _shaperOut!.connect(_compressor!);
    _shaperOut!.connect(_echoDelay!);
    _echoDelay!.connect(_echoFeedback!);
    _echoFeedback!.connect(_echoDelay!);
    _echoDelay!.connect(_echoWet!);
    _echoWet!.connect(_compressor!);

    _shaperOut!.connect(_roomDelay!);
    _roomDelay!.connect(_roomFeedback!);
    _roomFeedback!.connect(_roomDelay!);
    _roomDelay!.connect(_roomWet!);
    _roomWet!.connect(_compressor!);

    _compressor!.connect(_makeupGain!);
    _makeupGain!.connect(_masterGain!);
    _masterGain!.connect(_analyser!);
    _analyser!.connect(ctx.destination);

    applyDsp(_currentProfile);
  }

  JSFloat32Array _makeSaturationCurve(double amount) {
    final k = (amount.abs().clamp(0.0, 1.0)) * 28.0 + 0.01;
    const samples = 512;
    final curve = Float32List(samples);
    for (var i = 0; i < samples; i++) {
      final x = i * 2.0 / samples - 1.0;
      curve[i] = ((1.0 + k) * x) / (1.0 + k * x.abs());
    }
    return curve.toJS;
  }

  double _linearGainToDb(double linear) {
    final safe = linear.clamp(0.04, 3.5);
    return (20.0 * math.log(safe) / math.ln10).clamp(-22.0, 14.0);
  }

  void _applyPlaybackRate() {
    final audio = _audio;
    if (audio == null) return;
    final pitchRatio = math
        .pow(2.0, _currentProfile.pitchShiftSemitones / 12.0)
        .toDouble();
    final wobble = _currentProfile.wowFlutterDepth > 0.0001
        ? math.sin(_wowPhase) * _currentProfile.wowFlutterDepth
        : 0.0;
    audio.playbackRate = (_baseSpeed * pitchRatio * (1.0 + wobble)).clamp(
      0.5,
      2.0,
    );
  }

  void _syncWowTimer() {
    _wowTimer?.cancel();
    _wowTimer = null;
    if (_currentProfile.wowFlutterDepth <= 0.0001 || !isPlaying) {
      _applyPlaybackRate();
      return;
    }
    final periodMs = _currentProfile.wowFlutterPeriodMs.clamp(200, 3000);
    _wowTimer = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!isPlaying) return;
      _wowPhase = (_wowPhase + (2 * math.pi * 55.0 / periodMs)) % (2 * math.pi);
      _applyPlaybackRate();
    });
  }

  void applyDsp(DspProfile profile) {
    _currentProfile = profile;
    if (_ctx == null) return;

    // 0. Physical speaker cabinet low-cut (true dual HP + LP band-limiting)
    _highPass?.frequency.value = profile.lowCutHz > 25.0
        ? profile.lowCutHz.clamp(30.0, 600.0)
        : 18.0;

    // 1. 6-band Sculpted Speaker EQ
    if (profile.eqEnabled) {
      _eqSub?.gain.value = _linearGainToDb(profile.eqSubGain);
      _eqBass?.gain.value = _linearGainToDb(profile.eqBassGain);
      _eqLowMid?.gain.value = _linearGainToDb(profile.eqLowMidGain);
      _eqMid?.gain.value = _linearGainToDb(profile.eqMidGain);
      _eqPres?.gain.value = _linearGainToDb(profile.eqPresenceGain);
      _eqHigh?.gain.value = _linearGainToDb(profile.eqTrebleGain);
    } else {
      _eqSub?.gain.value = 0.0;
      _eqBass?.gain.value = 0.0;
      _eqLowMid?.gain.value = 0.0;
      _eqMid?.gain.value = 0.0;
      _eqPres?.gain.value = 0.0;
      _eqHigh?.gain.value = 0.0;
    }

    // 2. Bass Boost
    if (profile.bassBoostEnabled &&
        profile.bassBoostAmount > 0.0 &&
        profile.bassBoostWet > 0.0) {
      _bassBoost?.gain.value =
          (profile.bassBoostAmount * profile.bassBoostWet * 2.1).clamp(
            0.0,
            14.0,
          );
    } else {
      _bassBoost?.gain.value = 0.0;
    }

    // 3. Resonant Biquad Filter (LP / HP / BP) with smooth dry/wet blend
    if (profile.biquadEnabled && profile.biquadWet > 0.0) {
      _biquad?.type = switch (profile.biquadMode) {
        BiquadMode.lowPass => 'lowpass',
        BiquadMode.highPass => 'highpass',
        BiquadMode.bandPass => 'bandpass',
      };
      _biquad?.frequency.value = profile.biquadFrequencyHz.clamp(60.0, 18000.0);
      _biquad?.q.value = profile.biquadResonance.clamp(0.3, 8.0);
      final w = profile.biquadWet.clamp(0.0, 1.0);
      _biquadWet?.gain.value = w;
      _biquadDry?.gain.value = 1.0 - w;
    } else {
      _biquadWet?.gain.value = 0.0;
      _biquadDry?.gain.value = 1.0;
    }

    // 4. Warm analog/tape saturation
    if (profile.saturationEnabled &&
        profile.saturationAmount.abs() > 0.01 &&
        profile.saturationWet > 0.0) {
      _shaper?.curve = _makeSaturationCurve(profile.saturationAmount);
      final w = profile.saturationWet.clamp(0.0, 1.0);
      _shaperWet?.gain.value = w;
      _shaperDry?.gain.value = 1.0 - w * 0.7;
    } else {
      _shaperWet?.gain.value = 0.0;
      _shaperDry?.gain.value = 1.0;
    }

    // 5a. Echo delay (Karaoke slapback / Car cabin / Living-room wall bounce)
    if (profile.echoEnabled && profile.echoWet > 0.01) {
      _echoDelay?.delayTime.value = profile.echoDelaySec.clamp(0.02, 1.2);
      _echoFeedback?.gain.value = profile.echoDecay.clamp(0.05, 0.72);
      _echoWet?.gain.value = (profile.echoWet * 0.85).clamp(0.0, 0.85);
    } else {
      _echoFeedback?.gain.value = 0.0;
      _echoWet?.gain.value = 0.0;
    }

    // 5b. Parallel room reflection loop (runs simultaneously with echo for KTV / Car / TV)
    if (profile.reverbEnabled && profile.reverbWet > 0.04) {
      _roomDelay?.delayTime.value = (0.022 + profile.reverbRoomSize * 0.068)
          .clamp(0.02, 0.15);
      _roomFeedback?.gain.value = (profile.reverbRoomSize * 0.44).clamp(
        0.10,
        0.52,
      );
      _roomWet?.gain.value = (profile.reverbWet * 0.58).clamp(0.0, 0.48);
    } else {
      _roomFeedback?.gain.value = 0.0;
      _roomWet?.gain.value = 0.0;
    }

    // 6. Broadcast / TV AGC limiter + smooth makeup gain for even perceived volume
    if (profile.limiterEnabled) {
      final thresh = profile.limiterThresholdDb.clamp(-24.0, -1.0);
      _compressor?.threshold.value = thresh;
      _compressor?.ratio.value = thresh <= -8.0 ? 10.0 : 3.5;
      _makeupGain?.gain.value = thresh <= -8.0
          ? 1.32
          : (thresh <= -5.0 ? 1.14 : 1.0);
    } else {
      _compressor?.threshold.value = -1.0;
      _compressor?.ratio.value = 1.5;
      _makeupGain?.gain.value = 1.0;
    }

    _syncWowTimer();
  }

  void play(
    String assetPath, {
    double volume = 1.0,
    double speed = 1.0,
    required VoidCallback onEnded,
  }) {
    _onEnded = onEnded;
    _volume = volume.clamp(0.0, 1.0);
    _baseSpeed = speed.clamp(0.5, 2.0);
    _ensureContext();

    try {
      _source?.disconnect();
    } catch (_) {}
    _source = null;
    _audio?.pause();
    _audio = null;

    final url = _resolveAssetUrl(assetPath);
    final audio = _JsAudioElement(url)
      ..crossOrigin = 'anonymous'
      ..volume = 1.0;
    _audio = audio;
    _applyPlaybackRate();

    if (_ctx != null && _highPass != null) {
      try {
        _source = _ctx!.createMediaElementSource(audio);
        _source!.connect(_highPass!);
        _masterGain?.gain.value = _volume;
      } catch (e) {
        debugPrint('WebAudio source attach fallback: $e');
        audio.volume = _volume;
      }
    } else {
      audio.volume = _volume;
    }

    audio.onended = (() {
      _onEnded?.call();
    }).toJS;

    _safePlay(audio, 'music');
    _syncWowTimer();
  }

  void pause() {
    _audio?.pause();
    _ambientAudio?.pause();
    _wowTimer?.cancel();
  }

  void resume() {
    _ensureContext();
    if (_audio != null) {
      _safePlay(_audio!, 'resume');
    }
    if (_ambientAudio != null && _activeAmbientUrl != null) {
      _safePlay(_ambientAudio!, 'ambient');
    }
    _syncWowTimer();
  }

  void stop() {
    _wowTimer?.cancel();
    _audio?.pause();
    if (_audio != null) {
      _audio!.currentTime = 0;
    }
    _ambientAudio?.pause();
  }

  void seek(Duration position) {
    if (_audio != null) {
      _audio!.currentTime = position.inMilliseconds / 1000.0;
    }
  }

  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
    if (_masterGain != null) {
      _masterGain!.gain.value = _volume;
    } else if (_audio != null) {
      _audio!.volume = _volume;
    }
  }

  void setSpeed(double speed) {
    _baseSpeed = speed.clamp(0.5, 2.0);
    _applyPlaybackRate();
  }

  void syncAmbientTexture(String? assetPath, double volume, bool playing) {
    final desiredVol = volume.clamp(0.0, 1.0);
    if (assetPath == null || desiredVol <= 0.005) {
      _ambientAudio?.pause();
      _activeAmbientUrl = null;
      return;
    }

    final url = _resolveAssetUrl(assetPath);
    if (_ambientAudio == null || _activeAmbientUrl != url) {
      _ambientAudio?.pause();
      _ambientAudio = _JsAudioElement(url)
        ..loop = true
        ..volume = desiredVol;
      _activeAmbientUrl = url;
    } else {
      _ambientAudio!.volume = desiredVol;
    }

    if (playing) {
      _safePlay(_ambientAudio!, 'ambient');
    } else {
      _ambientAudio!.pause();
    }
  }

  void playSfx(String assetPath, double volume) {
    final url = _sfxUrls.putIfAbsent(
      assetPath,
      () => _resolveAssetUrl(assetPath),
    );
    final sfx = _JsAudioElement(url)..volume = volume.clamp(0.0, 1.0);
    _safePlay(sfx, 'sfx');
  }

  bool readSpectrum(Float32List outBins, List<double> outStereoLr) {
    final analyser = _analyser;
    final jsBuf = _jsFreqBuffer;
    if (analyser == null || jsBuf == null || !isPlaying) return false;
    analyser.getByteFrequencyData(jsBuf);
    final buf = jsBuf.toDart;
    final len = buf.length;
    if (len == 0) return false;

    final step = (len / 32).floor().clamp(1, len);
    double lowSum = 0.0;
    double highSum = 0.0;
    for (var i = 0; i < 32; i++) {
      final idx = (i * step).clamp(0, len - 1);
      final v = (buf[idx] / 255.0).clamp(0.0, 1.0);
      outBins[i] = v;
      if (i < 16) {
        lowSum += v;
      } else {
        highSum += v;
      }
    }
    final left = ((lowSum / 16.0) * 1.45).clamp(0.0, 1.0);
    final right = (((lowSum * 0.55 + highSum * 0.45) / 16.0) * 1.55).clamp(
      0.0,
      1.0,
    );
    outStereoLr[0] = left;
    outStereoLr[1] = right;
    return true;
  }

  Duration get position {
    if (_audio != null) {
      final t = _audio!.currentTime.toDouble();
      if (t.isFinite) {
        return Duration(milliseconds: (t * 1000).round());
      }
    }
    return Duration.zero;
  }

  Duration get duration {
    if (_audio != null) {
      final d = _audio!.duration.toDouble();
      if (d.isFinite && d > 0) {
        return Duration(milliseconds: (d * 1000).round());
      }
    }
    return Duration.zero;
  }

  bool get isPlaying => _audio != null && !_audio!.paused && !_audio!.ended;
}

PlatformWebAudioPlayer createPlatformWebAudioPlayer() =>
    PlatformWebAudioPlayer();
