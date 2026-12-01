import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_registry.dart';

void main() {
  group('MediumRegistry', () {
    test('registers all 10 physical mediums with unique IDs', () {
      expect(MediumRegistry.all.length, 10);
      final ids = MediumRegistry.all.map((m) => m.id).toSet();
      expect(ids.length, 10);
    });

    test('distributes mediums accurately across Wave 1, Wave 2, and Wave 3', () {
      expect(MediumRegistry.byWave(MediumWave.wave1).length, 3);
      expect(MediumRegistry.byWave(MediumWave.wave2).length, 4);
      expect(MediumRegistry.byWave(MediumWave.wave3).length, 3);
    });

    test('byId returns exact medium and falls back safely for unknown IDs', () {
      final vinyl = MediumRegistry.byId('vinyl_player');
      expect(vinyl.name, 'Vinyl Turntable');
      expect(vinyl.defaultDspProfile.id, 'vinyl_player');

      final fallback = MediumRegistry.byId('non_existent_medium');
      expect(fallback.id, MediumRegistry.defaultMediumId);
    });

    test('Wave 1 flagship mediums expose full custom hardware UIs', () {
      final wave1 = MediumRegistry.byWave(MediumWave.wave1);
      expect(wave1.every((m) => m.hasCustomHardwareUi), isTrue);
    });

    test('every registered medium maps to a dedicated hero cutout PNG asset', () {
      for (final m in MediumRegistry.all) {
        final path = MediumRegistry.heroCutoutAsset(m.id);
        expect(path, startsWith('assets/mediums/'));
        expect(path, endsWith('.png'));
      }
      expect(MediumRegistry.indexOfId('vinyl_player'), 1);
      expect(MediumRegistry.indexOfId('missing_id'), 0);
    });
  });
}
