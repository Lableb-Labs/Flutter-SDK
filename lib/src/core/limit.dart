import '../di/locator.dart';
import '../domain/entities/global_settings_entity.dart';

/// The limit used when neither the app nor the dashboard sets one.
const int defaultLimit = 10;

/// The result limit (search page size, autocomplete and recommend `limit`)
/// for a request.
///
/// A value passed by the app ([explicit]) always wins. Otherwise the
/// dashboard's `limit` from [GlobalSettings] is used, and [defaultLimit] when
/// settings have none (or are not loaded).
///
/// Call after `sdkSettingsReady()` so loaded settings are seen.
int resolveLimit(int? explicit) {
  if (explicit != null) return explicit;
  final fromSettings = locator.isRegistered<GlobalSettings>()
      ? locator<GlobalSettings>().limit
      : null;
  if (fromSettings != null && fromSettings >= 1) return fromSettings;
  return defaultLimit;
}
