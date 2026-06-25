import 'package:bc_blog_posts_app/models/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsService {
  static const _baseUrlKey = 'settings_base_url';
  static const selectedBlogContentIdKey = 'settings_blog_content_id';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_baseUrlKey) ?? '';
    final blogContentId = prefs.getInt(selectedBlogContentIdKey);
    return AppSettings(
      baseUrl: url,
      selectedBlogContentId: blogContentId,
    );
  }

  Future<AppSettings> saveSettings({
    required String baseUrl,
    int? selectedBlogContentId,
  }) async {
    final normalized = baseUrl.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, normalized);
    if (selectedBlogContentId == null) {
      await prefs.remove(selectedBlogContentIdKey);
    } else {
      await prefs.setInt(selectedBlogContentIdKey, selectedBlogContentId);
    }

    return AppSettings(
      baseUrl: normalized,
      selectedBlogContentId: selectedBlogContentId,
    );
  }
}
