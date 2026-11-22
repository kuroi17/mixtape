import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Handles local audio read permissions across Android 13+ (`READ_MEDIA_AUDIO`)
/// and Android 12 and below (`READ_EXTERNAL_STORAGE`).
class AudioPermissionService {
  const AudioPermissionService();

  Future<bool> hasPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;

    final audioStatus = await Permission.audio.status;
    if (audioStatus.isGranted) return true;

    final storageStatus = await Permission.storage.status;
    return storageStatus.isGranted;
  }

  Future<({bool granted, bool permanentlyDenied})> requestPermission() async {
    if (kIsWeb || !Platform.isAndroid) {
      return (granted: true, permanentlyDenied: false);
    }

    // Request READ_MEDIA_AUDIO (Android 13+); on Android <=12 fall back to
    // READ_EXTERNAL_STORAGE.
    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted) {
      return (granted: true, permanentlyDenied: false);
    }

    final storageStatus = await Permission.storage.request();
    if (storageStatus.isGranted) {
      return (granted: true, permanentlyDenied: false);
    }

    final permanent =
        audioStatus.isPermanentlyDenied || storageStatus.isPermanentlyDenied;
    return (granted: false, permanentlyDenied: permanent);
  }

  Future<bool> openSystemSettings() => openAppSettings();
}
