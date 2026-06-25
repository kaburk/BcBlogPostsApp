import 'package:bc_blog_posts_app/providers/auth_provider.dart';
import 'package:bc_blog_posts_app/providers/blog_content_provider.dart';
import 'package:bc_blog_posts_app/providers/app_settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _baseUrlController = TextEditingController();
  int? _selectedBlogContentId;
  bool _initialized = false;
  bool _saving = false;
  bool _hasSettingsChanged = false;

  @override
  void dispose() {
    _baseUrlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final current = ref.read(appSettingsProvider).valueOrNull;
    final normalizedBaseUrl = _baseUrlController.text.trim();
    final nextBlogContentId = _selectedBlogContentId;
    if (current != null &&
        current.baseUrl.trim() == normalizedBaseUrl &&
        current.selectedBlogContentId == nextBlogContentId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('変更はありません')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await ref
          .read(appSettingsProvider.notifier)
          .saveSettings(
            baseUrl: normalizedBaseUrl,
            selectedBlogContentId: nextBlogContentId,
          );
      if (!mounted) {
        return;
      }
      _hasSettingsChanged = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('設定を保存しました')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final authState = ref.watch(authStateProvider);
    final isLoggedIn = authState.valueOrNull != null;
    final blogContentsAsync = ref.watch(blogContentListProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        Navigator.of(context).pop(_hasSettingsChanged);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_hasSettingsChanged),
          ),
          title: const Text('設定'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: settingsAsync.when(
          data: (settings) {
            if (!_initialized) {
              _baseUrlController.text = settings.baseUrl;
              _selectedBlogContentId = settings.selectedBlogContentId;
              _initialized = true;
            }

            return Form(
              key: _formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: _baseUrlController,
                    decoration: const InputDecoration(
                      labelText: 'baserCMS API URL',
                      hintText: '例: https://localhost',
                    ),
                    validator: (value) {
                      final input = value?.trim() ?? '';
                      if (input.isEmpty) {
                        return 'URLを入力してください';
                      }
                      final uri = Uri.tryParse(input);
                      if (uri == null ||
                          (uri.scheme != 'http' && uri.scheme != 'https') ||
                          uri.host.isEmpty) {
                        return 'http または https のURLを入力してください';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'iOSシミュレータは https://localhost、Androidエミュレータは https://10.0.2.2 を使います。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (isLoggedIn) ...[
                    const SizedBox(height: 20),
                    blogContentsAsync.when(
                      data: (items) {
                        if (items.isEmpty) {
                          return Text(
                            'ブログ一覧を取得できませんでした。API側の権限とブログコンテンツを確認してください。',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        }

                        if (_selectedBlogContentId == null ||
                            !items.any((item) => item.id == _selectedBlogContentId)) {
                          _selectedBlogContentId = items.first.id;
                        }

                        return DropdownButtonFormField<int>(
                          value: _selectedBlogContentId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: '投稿対象ブログ',
                          ),
                          selectedItemBuilder: (context) => items
                              .map(
                                (item) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          items: items
                              .map(
                                (item) => DropdownMenuItem<int>(
                                  value: item.id,
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _saving
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedBlogContentId = value;
                                  });
                                },
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(),
                      ),
                      error: (error, _) => Text(
                        'ブログ一覧の取得に失敗: $error',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                    Text(
                      'ログイン後に「投稿対象ブログ」を選択できます。',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save),
                    label: Text(_saving ? '保存中...' : '保存'),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('読み込み失敗: $error')),
          ),
        ),
      ),
    );
  }
}
