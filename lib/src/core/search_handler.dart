import '../di/locator.dart';
import '../domain/entities/global_settings_entity.dart';

/// The handler used when neither the app nor the dashboard names one.
const String defaultSearchHandler = 'default';

/// The search handler for a search or search feedback request.
///
/// A non-blank [explicit] handler (passed by the app) always wins. Otherwise
/// the dashboard's `searchHandler` from [GlobalSettings] is used, and
/// [defaultSearchHandler] when settings have none (or are not loaded).
///
/// Call after `sdkSettingsReady()` so loaded settings are seen.
String resolveSearchHandler(String? explicit) {
  if (explicit != null && explicit.trim().isNotEmpty) return explicit;
  final fromSettings = locator.isRegistered<GlobalSettings>()
      ? locator<GlobalSettings>().searchHandler
      : null;
  if (fromSettings != null && fromSettings.trim().isNotEmpty) {
    return fromSettings.trim();
  }
  return defaultSearchHandler;
}
