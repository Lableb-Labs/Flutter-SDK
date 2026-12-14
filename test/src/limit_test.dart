// The dashboard's `limit` is used for the search page size and the
// autocomplete and recommend `limit` when the app passes none; otherwise 10.
// Runs the real SDK with stubbed transports.
// ignore_for_file: deprecated_member_use_from_same_package

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lableb_flutter_sdk/lableb_flutter_sdk.dart';
import 'package:lableb_flutter_sdk/src/api/settings_api_client.dart';

/// Records every request and answers with [body], or fails when [fail].
class _Stub implements HttpClientAdapter {
  _Stub(this.body, {this.fail = false});

  final Map<String, dynamic> body;
  final bool fail;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (fail) throw DioException(requestOptions: options, message: 'down');
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _apiBody = {
  'time': 1,
  'code': 200,
  'response': {'found_documents': 100, 'results': []},
};

/// A third-party implementation written against the old signatures. It only
/// has to compile: the public interfaces must not have changed.
class _LegacyImpl
    implements
        SearchRepository,
        AutocompleteRepository,
        RecommenderRepository,
        FeedbackRepository {
  int? lastPageSize;
  int? lastAutocompleteLimit;
  int? lastRecommendLimit;

  @override
  Future<SearchResult> search({
    required String query,
    Map<String, dynamic>? filters,
    Map<String, String>? sort,
    int page = 1,
    int pageSize = 10,
    String handler = 'default',
  }) async {
    lastPageSize = pageSize;
    return SearchResult(
      results: const [],
      pagination:
          PaginationModel(currentPage: page, totalPages: 0, totalItems: 0),
      totalResults: 0,
    );
  }

  @override
  Future<List<AutocompleteEntity>> getSuggestions({
    required String query,
    int limit = 10,
    Map<String, dynamic>? filters,
    String handler = 'default',
  }) async {
    lastAutocompleteLimit = limit;
    return const [];
  }

  @override
  Future<List<RecommenderEntity>> getRecommendations({
    String? userId,
    String? itemId,
    int limit = 10,
    Map<String, dynamic>? filters,
    Map<String, dynamic>? context,
  }) async {
    lastRecommendLimit = limit;
    return const [];
  }

  @override
  Future<void> submitSearchFeedbackEvent({
    String handler = 'default',
    required String query,
    required SearchFeedbackEventType eventType,
    required String itemId,
    required int itemOrder,
    double? itemPrice,
    int? itemQuantity,
    String? cartId,
    String? url,
    String? sessionId,
    String? userId,
    String? userIp,
    String? userCountry,
    String? requestSource,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late LablebSDK sdk;
  late _Stub apiStub;

  Future<void> build(Map<String, dynamic> settings, {bool fail = false}) async {
    sdk = LablebSDK(
      baseUrl: 'https://api.lableb.com',
      apiKey: 'k',
      platformName: 'test-project',
    );
    locator<SettingsApiClient>().dio.httpClientAdapter =
        _Stub({'response': settings}, fail: fail);
    apiStub = _Stub(_apiBody);
    sdk.apiClient.dio.httpClientAdapter = apiStub;
    await sdkSettingsReady();
  }

  Map<String, dynamic> lastQuery() => apiStub.requests.last.queryParameters;

  group('SettingsResponse.limit', () {
    test('reads ints, whole-number doubles and numeric strings', () {
      for (final raw in [20, 20.0, '20', ' 20 ']) {
        final entity = SettingsResponse.fromJson({
          'response': {'limit': raw}
        }).toEntity();
        expect(entity.limit, 20, reason: '$raw');
      }
    });

    test('is null when missing, not positive, fractional or not a number', () {
      for (final raw in [null, 0, -1, 2.5, 'x', '', true, <int>[]]) {
        final response = raw == null ? <String, dynamic>{} : {'limit': raw};
        expect(SettingsResponse.fromJson({'response': response}).limit, isNull,
            reason: '$raw');
      }
    });
  });

  group('settings with limit: 25', () {
    setUp(() => build({'limit': 25, 'hasRecommendation': true}));

    test('LablebSDK.limit exposes it', () {
      expect(LablebSDK.limit, 25);
    });

    test('search() without pageSize uses it', () async {
      final res = await sdk.search.search(query: 'a');
      expect(lastQuery()['limit'], 25);
      expect(lastQuery()['skip'], 0);
      expect(res.pagination.itemsPerPage, 25);
      expect(res.pagination.totalPages, 4); // 100 results / 25
    });

    test('works through a variable typed as the public interface', () async {
      final SearchRepository search = sdk.search;
      await search.search(query: 'a', page: 2);
      expect(lastQuery()['limit'], 25);
      expect(lastQuery()['skip'], 25);
      final AutocompleteRepository autocomplete = sdk.autocomplete;
      await autocomplete.getSuggestions(query: 'a');
      expect(lastQuery()['limit'], 25);
      final RecommenderRepository recommender = sdk.recommender;
      await recommender.getRecommendations(itemId: 'i');
      expect(lastQuery()['limit'], 25);
    });

    test('searchRequest() without paginate, or paginate(page:) only', () async {
      await sdk.searchRequest().forQuery('a').send();
      expect(lastQuery()['limit'], 25);
      final res =
          await sdk.searchRequest().forQuery('a').paginate(page: 3).send();
      expect(lastQuery()['limit'], 25);
      expect(lastQuery()['skip'], 50);
      expect(res.pagination.itemsPerPage, 25);
    });

    test('autocomplete and recommend builder use it', () async {
      await sdk.autocomplete.getSuggestions(query: 'a');
      expect(lastQuery()['limit'], 25);
      await sdk.recommendations().forItem('i').send();
      expect(lastQuery()['limit'], 25);
    });

    test('explicit values win, including an explicit 10', () async {
      await sdk.search.search(query: 'a', pageSize: 5);
      expect(lastQuery()['limit'], 5);
      await sdk.search.search(query: 'a', pageSize: 10);
      expect(lastQuery()['limit'], 10);
      await sdk.searchRequest().forQuery('a').paginate(pageSize: 10).send();
      expect(lastQuery()['limit'], 10);
      await sdk.autocomplete.getSuggestions(query: 'a', limit: 3);
      expect(lastQuery()['limit'], 3);
      await sdk.recommender.getRecommendations(itemId: 'i', limit: 10);
      expect(lastQuery()['limit'], 10);
      await sdk.recommendations().forItem('i').limit(7).send();
      expect(lastQuery()['limit'], 7);
    });
  });

  group('settings without limit (unchanged behavior)', () {
    setUp(() => build({'hasRecommendation': true}));

    test('everything uses 10', () async {
      expect(LablebSDK.limit, isNull);
      final res = await sdk.search.search(query: 'a', page: 2);
      expect(lastQuery()['limit'], 10);
      expect(lastQuery()['skip'], 10);
      expect(res.pagination.itemsPerPage, 10);
      await sdk.searchRequest().forQuery('a').paginate(page: 2).send();
      expect(lastQuery()['limit'], 10);
      expect(lastQuery()['skip'], 10);
      await sdk.autocomplete.getSuggestions(query: 'a');
      expect(lastQuery()['limit'], 10);
      await sdk.recommendations().forItem('i').send();
      expect(lastQuery()['limit'], 10);
    });
  });

  test('a failed settings fetch falls back to 10', () async {
    await build({}, fail: true);
    expect(LablebSDK.limit, isNull);
    await sdk.searchRequest().forQuery('a').send();
    expect(lastQuery()['limit'], 10);
  });

  test('third-party implementations with the old signatures still work',
      () async {
    await build({'limit': 25, 'hasRecommendation': true});
    final legacy = _LegacyImpl();
    await locator.unregister<SearchRepository>();
    locator.registerSingleton<SearchRepository>(legacy);
    await locator.unregister<RecommenderRepository>();
    locator.registerSingleton<RecommenderRepository>(legacy);

    // Called directly through the interface: their own default applies.
    final SearchRepository s = legacy;
    final AutocompleteRepository a = legacy;
    final RecommenderRepository r = legacy;
    await s.search(query: 'a');
    await a.getSuggestions(query: 'a');
    await r.getRecommendations(itemId: 'i');
    expect(legacy.lastPageSize, 10);
    expect(legacy.lastAutocompleteLimit, 10);
    expect(legacy.lastRecommendLimit, 10);

    // Through the builders: they receive the resolved value.
    await sdk.searchRequest().forQuery('a').send();
    expect(legacy.lastPageSize, 25);
    await sdk.recommendations().forItem('i').send();
    expect(legacy.lastRecommendLimit, 25);
  });
}
