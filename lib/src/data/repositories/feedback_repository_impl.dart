import '../../api/api_client.dart';
import '../../core/search_handler.dart';
import '../../di/locator.dart';
import '../../exceptions/exceptions.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../requests/search_feedback_event_request.dart';
import '../requests/autocomplete_feedback_event_request.dart';
import '../requests/recommend_feedback_event_request.dart';
import '../responses/feedback_event_response.dart';

/// Implementation of [FeedbackRepository] for feedback operations.
/// 
/// This repository handles all communication with the feedback API endpoints.
class FeedbackRepositoryImpl implements FeedbackRepository {
  /// The API client for making HTTP requests.
  final ApiClientBase _apiClient;

  FeedbackRepositoryImpl(this._apiClient);

  @override
  Future<void> submitSearchFeedbackEvent({
    // Nullable with no default, like SearchRepositoryImpl.search: an omitted
    // handler arrives as null and the dashboard's searchHandler applies.
    String? handler,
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
    await sdkSettingsReady();
    final options = locator<LablebSdkOptions>();
    final platformName = options.platformName;
    if (platformName == null || platformName.trim().isEmpty) {
      throw ValidationException(
        'platformName is required to submit search feedback. Pass '
        'platformName when constructing LablebSDK (see '
        'docs.lableb.com/docs/cse/rest/feedback/search-feedback).',
      );
    }

    final request = SearchFeedbackEventRequest(
      platformName: platformName,
      indexName: options.indexName,
      handler: resolveSearchHandler(handler),
      query: query,
      eventType: eventType,
      itemId: itemId,
      itemOrder: itemOrder,
      itemPrice: itemPrice,
      itemQuantity: itemQuantity,
      cartId: cartId,
      url: url,
      sessionId: sessionId,
      userId: userId,
      userIp: userIp,
      userCountry: userCountry,
      // An event without its own source falls back to the SDK-wide one.
      requestSource: requestSource ?? options.requestSource,
    );

    final response = await _apiClient.post(
      request.buildPath(),
      data: request.toBody(),
      queryParameters: {'apikey': _apiClient.apiKey},
    );

    // Response payload shape differs from other feedback endpoints.
    final feedbackEventResponse = FeedbackEventResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    if (!feedbackEventResponse.isSuccess) {
      throw Exception(
        'Feedback event failed with code ${feedbackEventResponse.code}',
      );
    }
  }

  @override
  Future<void> submitSearchFeedback({
    required String query,
    required String resultId,
    required String feedbackValue,
    Map<String, dynamic>? metadata,
  }) async {
    await sdkSettingsReady();
    try {
      // Backwards compatibility: map to click event with best-effort fields.
      final itemOrder = (metadata?['item_order'] as int?) ?? 1;
      final itemPrice = metadata?['item_price'] is num
          ? (metadata!['item_price'] as num).toDouble()
          : null;
      final url = metadata?['url'] as String?;
      final sessionId = metadata?['session_id'] as String?;
      final userId = metadata?['user_id'] as String?;
      final userIp = metadata?['user_ip'] as String?;
      final userCountry = metadata?['user_country'] as String?;
      final handler = metadata?['handler'] as String?;

      // The former `/feedback/search` fallback is gone: the documented API has
      // a single search-feedback endpoint, so this always delegates to it.
      await submitSearchFeedbackEvent(
        handler: handler,
        query: query,
        eventType: SearchFeedbackEventType.click,
        itemId: resultId,
        itemOrder: itemOrder,
        itemPrice: itemPrice,
        url: url,
        sessionId: sessionId,
        userId: userId,
        userIp: userIp,
        userCountry: userCountry,
      );
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> submitAutocompleteFeedbackEvent({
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
    await sdkSettingsReady();
    final options = locator<LablebSdkOptions>();
    final platformName = options.platformName;
    if (platformName == null || platformName.trim().isEmpty) {
      throw ValidationException(
        'platformName is required to submit autocomplete feedback. Pass '
        'platformName when constructing LablebSDK (see '
        'docs.lableb.com/docs/cse/rest/feedback/autocomplete-feedback).',
      );
    }

    final request = AutocompleteFeedbackEventRequest(
      platformName: platformName,
      indexName: options.indexName,
      handler: handler,
      query: query,
      eventType: eventType,
      itemId: itemId,
      itemOrder: itemOrder,
      itemPrice: itemPrice,
      itemQuantity: itemQuantity,
      cartId: cartId,
      url: url,
      sessionId: sessionId,
      userId: userId,
      userIp: userIp,
      userCountry: userCountry,
      // An event without its own source falls back to the SDK-wide one.
      requestSource: requestSource ?? options.requestSource,
    );

    final response = await _apiClient.post(
      request.buildPath(),
      data: request.toBody(),
      queryParameters: {'apikey': _apiClient.apiKey},
    );

    final feedbackEventResponse = FeedbackEventResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    if (!feedbackEventResponse.isSuccess) {
      throw Exception(
        'Feedback event failed with code ${feedbackEventResponse.code}',
      );
    }
  }

  @override
  Future<void> submitRecommendFeedbackEvent({
    String handler = 'default',
    required String sourceId,
    required String targetId,
    SearchFeedbackEventType? eventType,
    String? sourceTitle,
    String? sourceUrl,
    String? targetTitle,
    String? targetUrl,
    int? itemOrder,
    double? itemPrice,
    int? itemQuantity,
    String? cartId,
    String? sessionId,
    String? userId,
    String? userIp,
    String? userCountry,
    String? requestSource,
  }) async {
    await sdkSettingsReady();
    final options = locator<LablebSdkOptions>();
    final platformName = options.platformName;
    if (platformName == null || platformName.trim().isEmpty) {
      throw ValidationException(
        'platformName is required to submit recommendation feedback. Pass '
        'platformName when constructing LablebSDK (see '
        'docs.lableb.com/docs/cse/rest/feedback/recommendation-feedback).',
      );
    }

    final request = RecommendFeedbackEventRequest(
      platformName: platformName,
      indexName: options.indexName,
      handler: handler,
      sourceId: sourceId,
      targetId: targetId,
      eventType: eventType,
      sourceTitle: sourceTitle,
      sourceUrl: sourceUrl,
      targetTitle: targetTitle,
      targetUrl: targetUrl,
      itemOrder: itemOrder,
      itemPrice: itemPrice,
      itemQuantity: itemQuantity,
      cartId: cartId,
      sessionId: sessionId,
      userId: userId,
      userIp: userIp,
      userCountry: userCountry,
      // An event without its own source falls back to the SDK-wide one.
      requestSource: requestSource ?? options.requestSource,
    );

    final response = await _apiClient.post(
      request.buildPath(),
      data: request.toBody(),
      queryParameters: {'apikey': _apiClient.apiKey},
    );

    final feedbackEventResponse = FeedbackEventResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    if (!feedbackEventResponse.isSuccess) {
      throw Exception(
        'Feedback event failed with code ${feedbackEventResponse.code}',
      );
    }
  }
}
