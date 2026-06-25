import 'package:bc_blog_posts_app/models/app_settings.dart';
import 'package:bc_blog_posts_app/services/app_settings_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appSettingsServiceProvider = Provider<AppSettingsService>(
  (ref) => AppSettingsService(),
);

final appSettingsProvider =
    StateNotifierProvider<AppSettingsController, AsyncValue<AppSettings>>(
      (ref) => AppSettingsController(ref.read(appSettingsServiceProvider)),
    );

class AppSettingsController extends StateNotifier<AsyncValue<AppSettings>> {
  AppSettingsController(this._service) : super(const AsyncLoading()) {
    _init();
  }

  final AppSettingsService _service;

  Future<void> _init() async {
    final settings = await _service.load();
    state = AsyncData(settings);
  }

  Future<void> saveSettings({
    required String baseUrl,
    int? selectedBlogContentId,
  }) async {
    final current = state.valueOrNull ?? const AppSettings(baseUrl: '');
    state = const AsyncLoading();
    try {
      final updated = await _service.saveSettings(
        baseUrl: baseUrl,
        selectedBlogContentId: selectedBlogContentId,
      );
      state = AsyncData(updated);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(current);
      rethrow;
    }
  }
}
