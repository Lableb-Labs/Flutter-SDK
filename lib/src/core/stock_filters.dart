import '../domain/entities/global_settings_entity.dart';

/// Whether [platformName] belongs to a Salla store (`salla_...`).
bool isSallaPlatform(String? platformName) =>
    platformName?.trim().toLowerCase().startsWith('salla_') ?? false;

/// Adds the stock filters that [settings] call for to [params], the query
/// parameters of a search, autocomplete or recommend request.
///
/// Salla stores (`salla_...`):
/// - out-of-stock hidden: `is_available=true&status=sale`
/// - out-of-stock shown: `status=sale&status=out`
///
/// `quantity_from` is never sent for Salla, so
/// [GlobalSettings.disableQuantityFilter] has no effect there.
///
/// All other stores, Zid included:
/// - out-of-stock hidden: `is_available=true&quantity_from=1`, without
///   `quantity_from` when [GlobalSettings.disableQuantityFilter] is true
/// - out-of-stock shown: no stock filters
void applyStockFilters(
  Map<String, dynamic> params,
  GlobalSettings settings, {
  String? platformName,
}) {
  final showOutOfStock = settings.showOutofStackProducts;

  if (isSallaPlatform(platformName)) {
    if (!showOutOfStock) {
      params['is_available'] = true;
    }
    params['status'] = showOutOfStock ? ['sale', 'out'] : ['sale'];
    return;
  }

  if (!showOutOfStock) {
    params['is_available'] = true;
    if (!settings.disableQuantityFilter) {
      params['quantity_from'] = 1;
    }
  }
}
