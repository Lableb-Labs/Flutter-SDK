// The dashboard's searchHandler is used for search and search feedback when
// the app passes no handler. Runs the real SDK with stubbed transports.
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
  'response': {'found_documents': 0, 'results': []},
};

const _base = '/v2/projects/test-project/indices/index';

/// A third-party implementation written against the old signatures. It only
/// has to compile: the public interfaces must not have changed.
class _LegacyImpl implements SearchRepository, FeedbackRepository {
  String? lastSearchHandler;
  String? lastFeedbackHandler;

  @override
  Future<SearchResult> search({
    required String query,
    Map<String, dynamic>? filters,
    Map<String, String>? sort,
    int page = 1,
    int pageSize = 10,
    String handler = 'default',
  }) async {
    lastSearchHandler = handler;
    return SearchResult(
      results: const [],
      pagination:
          PaginationModel(currentPage: page, totalPages: 0, totalItems: 0),
      totalResults: 0,
    );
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
  }) async {
    lastFeedbackHandler = handler;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late LablebSDK sdk;
  late _Stub settingsStub;
  late _Stub apiStub;

  Future<void> build(Map<String, dynamic> settings, {bool fail = false}) async {
    sdk = LablebSDK(
      baseUrl: 'https://api.lableb.com',
      apiKey: 'k',
      platformName: 'test-project',
    );
    settingsStub = _Stub({'response': settings}, fail: fail);
    apiStub = _Stub(_apiBody);
    locator<SettingsApiClient>().dio.httpClientAdapter = settingsStub;
    sdk.apiClient.dio.httpClientAdapter = apiStub;
    await sdkSettingsReady();
  }

  String lastPath() => apiStub.requests.last.path;

  Future<void> searchFeedback({String? handler}) {
    final ready = sdk
        .searchFeedbackEvent()
        .forQuery('q')
        .event(SearchFeedbackEventType.click)
        .forItem(id: 'i', order: 1);
    return (handler == null ? ready : ready.withHandler(handler)).send();
  }

  group('SettingsResponse.searchHandler', () {
    test('is read, trimmed, and carried to GlobalSettings', () {
      final entity = SettingsResponse.fromJson({
        'response': {'searchHandler': ' hybrid '},
      }).toEntity();
      expect(entity.searchHandler, 'hybrid');
    });

    test('is null when missing, empty or not a string', () {
      for (final response in [
        <String, dynamic>{},
        {'searchHandler': '  '},
        {'searchHandler': 5},
      ]) {
        expect(
          SettingsResponse.fromJson({'response': response}).searchHandler,
          isNull,
          reason: '$response',
        );
      }
    });
  });

  group('settings with searchHandler: hybrid', () {
    setUp(() => build({'searchHandler': 'hybrid'}));

    test('LablebSDK.searchHandler exposes it', () {
      expect(LablebSDK.searchHandler, 'hybrid');
    });

    test('search() without a handler uses it', () async {
      await sdk.search.search(query: 'a');
      expect(lastPath(), '$_base/search/hybrid');
    });

    test('searchRequest() without withHandler uses it', () async {
      await sdk.searchRequest().forQuery('a').send();
      expect(lastPath(), '$_base/search/hybrid');
    });

    test('an explicit handler wins, including an explicit "default"', () async {
      for (final h in ['suggest', 'default']) {
        await sdk.search.search(query: 'a', handler: h);
        expect(lastPath(), '$_base/search/$h');
        await sdk.searchRequest().forQuery('a').withHandler(h).send();
        expect(lastPath(), '$_base/search/$h');
      }
    });

    test('search feedback builder follows it; an explicit handler wins',
        () async {
      await searchFeedback();
      expect(lastPath(), '$_base/search/hybrid/feedback/events');
      await searchFeedback(handler: 'default');
      expect(lastPath(), '$_base/search/default/feedback/events');
    });

    test('submitSearchFeedbackEvent without a handler follows it', () async {
      await sdk.feedback.submitSearchFeedbackEvent(
        query: 'q',
        eventType: SearchFeedbackEventType.click,
        itemId: 'i',
        itemOrder: 1,
      );
      expect(lastPath(), '$_base/search/hybrid/feedback/events');
    });

    test('legacy submitSearchFeedback follows it unless metadata names one',
        () async {
      await sdk.feedback.submitSearchFeedback(
          query: 'q', resultId: 'i', feedbackValue: 'click');
      expect(lastPath(), '$_base/search/hybrid/feedback/events');
      await sdk.feedback.submitSearchFeedback(
          query: 'q',
          resultId: 'i',
          feedbackValue: 'click',
          metadata: {'handler': 'suggest'});
      expect(lastPath(), '$_base/search/suggest/feedback/events');
    });

    test('the feedback payload still reports "default" when unset', () {
      final payload = SearchFeedbackEventBuilder()
          .forQuery('q')
          .event(SearchFeedbackEventType.click)
          .forItem(id: 'i', order: 1)
          .build();
      expect(payload.handler, 'default');
    });

    test('autocomplete and its feedback stay on "default"', () async {
      await sdk.autocomplete.getSuggestions(query: 'a');
      expect(lastPath(), '$_base/autocomplete/default');
      await sdk
          .autocompleteFeedback()
          .forQuery('a')
          .event(SearchFeedbackEventType.click)
          .forItem(id: 'i', order: 1)
          .send();
      expect(lastPath(), '$_base/autocomplete/default/feedback/events');
    });
  });

  group('settings without searchHandler (unchanged behavior)', () {
    setUp(() => build({}));

    test('everything uses "default"', () async {
      expect(LablebSDK.searchHandler, isNull);
      await sdk.search.search(query: 'a');
      expect(lastPath(), '$_base/search/default');
      await sdk.searchRequest().forQuery('a').send();
      expect(lastPath(), '$_base/search/default');
      await searchFeedback();
      expect(lastPath(), '$_base/search/default/feedback/events');
    });
  });

  test('a failed settings fetch falls back to "default"', () async {
    await build({}, fail: true);
    expect(LablebSDK.searchHandler, isNull);
    await sdk.searchRequest().forQuery('a').send();
    expect(lastPath(), '$_base/search/default');
  });

  test('third-party implementations with the old signatures still work',
      () async {
    await build({'searchHandler': 'hybrid'});
    final legacy = _LegacyImpl();
    await locator.unregister<SearchRepository>();
    locator.registerSingleton<SearchRepository>(legacy);
    await locator.unregister<FeedbackRepository>();
    locator.registerSingleton<FeedbackRepository>(legacy);

    // Called directly: their own default applies, as before.
    final SearchRepository asSearch = legacy;
    await asSearch.search(query: 'a');
    expect(legacy.lastSearchHandler, 'default');

    // Through the builders: they now receive the resolved handler.
    await sdk.searchRequest().forQuery('a').send();
    expect(legacy.lastSearchHandler, 'hybrid');
    await searchFeedback();
    expect(legacy.lastFeedbackHandler, 'hybrid');
  });
}
