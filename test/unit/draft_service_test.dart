import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:bc_blog_posts_app/services/draft_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DraftService', () {
    late DraftService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = DraftService();
    });

    test('下書きを保存して復元できる', () async {
      await service.saveDraft(
        title: 'テストタイトル',
        content: 'テスト本文',
        status: PostStatus.draft,
      );

      final draft = await service.loadDraft();

      expect(draft, isNotNull);
      expect(draft!.title, 'テストタイトル');
      expect(draft.content, 'テスト本文');
      expect(draft.status, PostStatus.draft);
    });

    test('下書きをクリアできる', () async {
      await service.saveDraft(
        title: 'タイトル',
        content: '本文',
        status: PostStatus.published,
      );

      await service.clearDraft();
      final draft = await service.loadDraft();

      expect(draft, isNull);
    });
  });
}
