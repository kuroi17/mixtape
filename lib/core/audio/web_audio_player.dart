import 'web_audio_player_stub.dart'
    if (dart.library.js_interop) 'web_audio_player_web.dart';

export 'web_audio_player_stub.dart'
    if (dart.library.js_interop) 'web_audio_player_web.dart';

PlatformWebAudioPlayer getWebAudioPlayer() => createPlatformWebAudioPlayer();
