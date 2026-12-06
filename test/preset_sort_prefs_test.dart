import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tab_generator/services/preset_storage_service.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Saved Presets "Sort by" persists across app restarts', () {
    test('defaults to Creation Date / ascending when nothing was ever saved', () async {
      final (sortBy, ascending) = await PresetStorageService().loadSortPrefs();
      expect(sortBy, 'Creation Date');
      expect(ascending, isTrue);
    });

    test('round-trips Name / descending', () async {
      final storage = PresetStorageService();
      await storage.saveSortPrefs('Name', false);
      final (sortBy, ascending) = await PresetStorageService().loadSortPrefs();
      expect(sortBy, 'Name');
      expect(ascending, isFalse);
    });

    test('round-trips Creation Date / descending (both fields are independent)', () async {
      final storage = PresetStorageService();
      await storage.saveSortPrefs('Creation Date', false);
      final (sortBy, ascending) = await PresetStorageService().loadSortPrefs();
      expect(sortBy, 'Creation Date');
      expect(ascending, isFalse);
    });

    test('a corrupted/unknown stored value falls back to Creation Date rather than crashing', () async {
      SharedPreferences.setMockInitialValues({'saved_presets_sort_by': 'Not A Real Sort'});
      final (sortBy, _) = await PresetStorageService().loadSortPrefs();
      expect(sortBy, 'Creation Date');
    });

    test('saving again overwrites the previous choice', () async {
      final storage = PresetStorageService();
      await storage.saveSortPrefs('Name', true);
      await storage.saveSortPrefs('Creation Date', false);
      final (sortBy, ascending) = await storage.loadSortPrefs();
      expect(sortBy, 'Creation Date');
      expect(ascending, isFalse);
    });
  });
}
