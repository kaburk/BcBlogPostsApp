import 'package:bc_blog_posts_app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('未ログイン時はログイン画面が表示される', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const ProviderScope(
        child: BcBlogPostsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ログイン'), findsWidgets);
  });
}
