import 'package:bc_blog_posts_app/models/post_draft.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DraftService {
  static const _draftKey = 'new_post_draft_v1';

  Future<PostDraft?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      return PostDraft.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDraft({
    required String title,
    required String content,
    required PostStatus status,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final draft = PostDraft(
      title: title,
      content: content,
      status: status,
      savedAt: DateTime.now(),
    );
    await prefs.setString(_draftKey, draft.toJson());
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftKey);
  }
}
