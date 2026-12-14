import 'package:flutter_test/flutter_test.dart';
import 'package:lableb_flutter_sdk/src/core/stock_filters.dart';
import 'package:lableb_flutter_sdk/src/domain/entities/global_settings_entity.dart';

void main() {
  Map<String, dynamic> apply(
    GlobalSettings settings,
    String? platformName, [
    Map<String, dynamic>? initial,
  ]) {
    final params = <String, dynamic>{...?initial};
    applyStockFilters(params, settings, platformName: platformName);
    return params;
  }

  group('isSallaPlatform', () {
    test('matches salla_ prefix, case-insensitively and trimmed', () {
      expect(isSallaPlatform('salla_123'), isTrue);
      expect(isSallaPlatform('SALLA_123'), isTrue);
      expect(isSallaPlatform('  salla_123 '), isTrue);
    });

    test('does not match other names', () {
      expect(isSallaPlatform('zid_123'), isFalse);
      expect(isSallaPlatform('test-project'), isFalse);
      expect(isSallaPlatform('my_salla_store'), isFalse);
      expect(isSallaPlatform('salla'), isFalse);
      expect(isSallaPlatform(''), isFalse);
      expect(isSallaPlatform(null), isFalse);
    });
  });

  group('applyStockFilters for Salla stores', () {
    test('out-of-stock hidden: is_available=true and status=[sale]', () {
      expect(apply(const GlobalSettings(), 'salla_1'), {
        'is_available': true,
        'status': ['sale'],
      });
    });

    test('out-of-stock shown: no is_available and status=[sale, out]', () {
      expect(
        apply(const GlobalSettings(showOutofStackProducts: true), 'salla_1'),
        {
          'status': ['sale', 'out'],
        },
      );
    });

    test('never sends quantity_from, whatever disableQuantityFilter is', () {
      for (final disable in [true, false]) {
        final params = apply(
          GlobalSettings(disableQuantityFilter: disable),
          'salla_1',
        );
        expect(params.containsKey('quantity_from'), isFalse);
      }
    });

    test('overrides a caller-supplied status filter', () {
      final params = apply(
        const GlobalSettings(),
        'salla_1',
        {'status': 'draft', 'q': 'x'},
      );
      expect(params['status'], ['sale']);
      expect(params['q'], 'x');
    });
  });

  group('applyStockFilters for other stores (unchanged behavior)', () {
    for (final name in ['zid_123', 'test-project', null]) {
      test('$name, out-of-stock hidden: is_available + quantity_from', () {
        expect(apply(const GlobalSettings(), name), {
          'is_available': true,
          'quantity_from': 1,
        });
      });

      test('$name, disableQuantityFilter: is_available only', () {
        expect(
          apply(const GlobalSettings(disableQuantityFilter: true), name),
          {'is_available': true},
        );
      });

      test('$name, out-of-stock shown: no stock filters', () {
        expect(
          apply(const GlobalSettings(showOutofStackProducts: true), name),
          isEmpty,
        );
      });

      test('$name never gets a status param', () {
        expect(
            apply(const GlobalSettings(), name).containsKey('status'), isFalse);
      });
    }
  });
}
