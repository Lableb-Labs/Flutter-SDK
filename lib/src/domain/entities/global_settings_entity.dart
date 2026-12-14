/// Merchant-level Lableb dashboard settings that affect SDK behavior.
///
/// Fetched once at SDK initialization from Lableb's settings endpoint.
class GlobalSettings {
  /// When false/unset, search, autocomplete and recommend results are
  /// restricted to in-stock products (`is_available=true&quantity_from=1`).
  ///
  /// Salla stores (`salla_...`) use different filters: `is_available=true`
  /// and `status=sale` when false, `status=sale&status=out` when true.
  final bool showOutofStackProducts;

  /// When false/unset, the recommender feature is disabled.
  final bool hasRecommendation;

  /// When true, search, autocomplete and recommend requests omit the
  /// `quantity_from` filter (independent of [showOutofStackProducts]'s
  /// `is_available` filter). Salla stores never send `quantity_from`, so it
  /// has no effect there.
  final bool disableQuantityFilter;

  /// The project's search API key (`searchAPIKey`), used by the SDK when the
  /// app does not pass its own `apiKey`. Null when the endpoint omits it.
  final String? searchApiKey;

  /// The project's search handler (`searchHandler`), used for search and
  /// search feedback when the app does not pass its own handler. Null when
  /// the endpoint omits it, in which case the SDK uses `'default'`.
  final String? searchHandler;

  /// The project's result limit (`limit`), used for the search page size and
  /// the autocomplete and recommend `limit` when the app passes none. Null
  /// when the endpoint omits it, in which case the SDK uses 10.
  final int? limit;

  const GlobalSettings({
    this.showOutofStackProducts = false,
    this.hasRecommendation = false,
    this.disableQuantityFilter = false,
    this.searchApiKey,
    this.searchHandler,
    this.limit,
  });

  /// Represents the "not fetched yet" / "fetch failed" state, matching
  /// Lableb's own documented false/unset semantics for both fields.
  const GlobalSettings.unset() : this();
}
