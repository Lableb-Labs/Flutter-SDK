import '../../api/api_client.dart';
import '../../core/limit.dart';
import '../../core/search_handler.dart';
import '../../core/stock_filters.dart';
import '../../di/locator.dart';
import '../../domain/entities/global_settings_entity.dart';
import '../../domain/repositories/search_repository.dart';
import '../../exceptions/exceptions.dart';
import '../requests/search_request.dart';
import '../responses/search_response.dart';

/// Implementation of [SearchRepository] for search operations.
///
/// Per Lableb's REST API docs (docs.lableb.com/docs/cse/rest), search is
/// scoped to `/v2/projects/{platformName}/indices/{indexName}/search/{handler}`
/// and authenticates via an `apikey` query parameter — not the
/// `Authorization: Bearer` header the rest of this SDK's [ApiClientBase]
/// sends by default (that header is harmless to leave in place).
class SearchRepositoryImpl implements SearchRepository {
  /// The API client for making HTTP requests.
  final ApiClientBase _apiClient;

  SearchRepositoryImpl(this._apiClient);

  @override
  Future<SearchResult> search({
    required String query,
    Map<String, dynamic>? filters,
    Map<String, String>? sort,
    int page = 1,
    // Nullable with no default (a valid override of the interface's
    // `int pageSize = 10`): an omitted value arrives as null and the
    // dashboard's limit applies.
    int? pageSize,
    // Nullable with no default (a valid override of the interface's
    // `String handler = 'default'`): Dart uses the invoked method's defaults,
    // so an omitted handler arrives here as null and the dashboard's
    // searchHandler applies.
    String? handler,
  }) async {
    await sdkSettingsReady();
    final resolvedHandler = resolveSearchHandler(handler);
    final resolvedPageSize = resolveLimit(pageSize);
    try {
      final options = locator<LablebSdkOptions>();
      final platformName = options.platformName;
      if (platformName == null || platformName.trim().isEmpty) {
        throw ValidationException(
          'platformName is required to perform search. Pass platformName '
          'when constructing LablebSDK (see docs.lableb.com/docs/cse/rest).',
        );
      }

      final request = SearchRequest(
        query: query,
        filters: filters,
        sort: sort,
        page: page,
        pageSize: resolvedPageSize,
        requestSource: options.requestSource,
        lang: options.lang,
        sessionId: options.sessionId,
      );

      final queryParameters = request.toQueryParameters();
      queryParameters['apikey'] = _apiClient.apiKey;
      applyStockFilters(
        queryParameters,
        locator<GlobalSettings>(),
        platformName: platformName,
      );

      final response = await _apiClient.get(
        '/v2/projects/$platformName/indices/${options.indexName}/search/$resolvedHandler',
        queryParameters: queryParameters,
      );

      final searchResponse = SearchResponse.fromJson(
        response.data as Map<String, dynamic>,
        page: page,
        pageSize: resolvedPageSize,
      );

      return SearchResult(
        results: searchResponse.results
            .map((model) => model.toEntity())
            .toList(),
        pagination: searchResponse.pagination,
        totalResults: searchResponse.totalResults,
        executionTime: searchResponse.executionTime,
      );
    } catch (e) {
      rethrow;
    }
  }
}

