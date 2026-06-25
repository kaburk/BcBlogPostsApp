import 'package:bc_blog_posts_app/providers/auth_provider.dart';
import 'package:bc_blog_posts_app/models/post.dart';
import 'package:bc_blog_posts_app/screens/login_screen.dart';
import 'package:bc_blog_posts_app/screens/new_post_screen.dart';
import 'package:bc_blog_posts_app/screens/post_list_screen.dart';
import 'package:bc_blog_posts_app/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BcBlogPostsApp extends ConsumerWidget {
  const BcBlogPostsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final isLoggedIn = authState.valueOrNull != null;
    final isLoading = authState.isLoading;

    final router = GoRouter(
      initialLocation: '/posts',
      redirect: (context, state) {
        if (isLoading) {
          return state.matchedLocation == '/splash' ? null : '/splash';
        }

        final inAuth = state.matchedLocation == '/login';
        final inSettings = state.matchedLocation == '/settings';
        if (!isLoggedIn && !inAuth && !inSettings) {
          return '/login';
        }
        if (isLoggedIn && inAuth) {
          return '/posts';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, _) => const _SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (_, _) => const LoginScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/posts',
          builder: (_, _) => const PostListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, state) => NewPostScreen(
                initialPost: state.extra is Post ? state.extra as Post : null,
              ),
            ),
          ],
        ),
      ],
    );

    return MaterialApp.router(
      title: 'baserCMS 投稿アプリ',
      routerConfig: router,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0A7C7A)),
        useMaterial3: true,
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
