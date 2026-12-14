import '../../domain/entities/global_settings_entity.dart';

/// Response model for the Lableb global settings endpoint.
///
/// Wraps the `{"response": {...}}` envelope returned by
/// `GET /v2/projects/{platformName}/settings`.
class SettingsResponse {
  final bool showOutofStackProducts;
  final bool hasRecommendation;
  final bool disableQuantityFilter;

  /// `searchAPIKey`, or null when it is missing or empty.
  final String? searchApiKey;

  /// `searchHandler`, or null when it is missing or empty.
  final String? searchHandler;

  /// `limit`, or null when it is missing, not a positive whole number, or
  /// not parseable.
  final int? limit;

  const SettingsResponse({
    required this.showOutofStackProducts,
    required this.hasRecommendation,
    required this.disableQuantityFilter,
    this.searchApiKey,
    this.searchHandler,
    this.limit,
  });

  factory SettingsResponse.fromJson(Map<String, dynamic> json) {
    final response = json['response'] as Map<String, dynamic>? ?? const {};
    final searchApiKey = (response['searchAPIKey'] as String?)?.trim();
    final rawHandler = response['searchHandler'];
    final searchHandler = rawHandler is String ? rawHandler.trim() : null;
    return SettingsResponse(
      showOutofStackProducts:
          response['showOutofStackProducts'] as bool? ?? false,
      hasRecommendation: response['hasRecommendation'] as bool? ?? false,
      disableQuantityFilter:
          response['disableQuantityFilter'] as bool? ?? false,
      searchApiKey:
          searchApiKey == null || searchApiKey.isEmpty ? null : searchApiKey,
      searchHandler: searchHandler == null || searchHandler.isEmpty
          ? null
          : searchHandler,
      limit: _parseLimit(response['limit']),
    );
  }

  static int? _parseLimit(Object? raw) {
    num? value;
    if (raw is num) {
      value = raw;
    } else if (raw is String) {
      value = num.tryParse(raw.trim());
    }
    if (value == null || !value.isFinite || value != value.truncate()) {
      return null;
    }
    final limit = value.toInt();
    return limit >= 1 ? limit : null;
  }

  GlobalSettings toEntity() => GlobalSettings(
        showOutofStackProducts: showOutofStackProducts,
        hasRecommendation: hasRecommendation,
        disableQuantityFilter: disableQuantityFilter,
        searchApiKey: searchApiKey,
        searchHandler: searchHandler,
        limit: limit,
      );
}
