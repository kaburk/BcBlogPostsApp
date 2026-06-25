import 'dart:async';

import 'package:bc_blog_posts_app/models/attached_image.dart';
import 'package:bc_blog_posts_app/models/post.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:bc_blog_posts_app/providers/draft_provider.dart';
import 'package:bc_blog_posts_app/providers/image_provider.dart';
import 'package:bc_blog_posts_app/providers/post_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NewPostScreen extends ConsumerStatefulWidget {
  const NewPostScreen({super.key, this.initialPost});

  final Post? initialPost;

  @override
  ConsumerState<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends ConsumerState<NewPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  PostStatus _status = PostStatus.draft;
  bool _isSaving = false;
  bool _isPickingImages = false;
  bool _isDraftLoaded = false;
  DateTime? _lastDraftSavedAt;
  final List<AttachedImage> _images = [];
  final ScrollController _imageScrollController = ScrollController();
  Timer? _debounce;

  bool get _isEditing => widget.initialPost != null;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_scheduleDraftSave);
    _contentController.addListener(_scheduleDraftSave);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeForm();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.removeListener(_scheduleDraftSave);
    _contentController.removeListener(_scheduleDraftSave);
    _titleController.dispose();
    _contentController.dispose();
    _imageScrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeForm() async {
    final initialPost = widget.initialPost;
    if (initialPost != null) {
      setState(() {
        _titleController.text = initialPost.title;
        _contentController.text = _stripLegacyImageSummary(initialPost.content);
        _status = initialPost.status;
        _images.addAll(initialPost.images);
        _isDraftLoaded = true;
      });
      return;
    }

    final draft = await ref.read(draftServiceProvider).loadDraft();
    if (!mounted) {
      return;
    }

    setState(() {
      _isDraftLoaded = true;
      if (draft == null) {
        return;
      }
      _titleController.text = draft.title;
      _contentController.text = draft.content;
      _status = draft.status;
      _lastDraftSavedAt = draft.savedAt;
    });
  }

  void _scheduleDraftSave() {
    if (_isEditing) {
      return;
    }

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _saveDraft(silent: true);
    });
  }

  Future<void> _saveDraft({required bool silent}) async {
    if (_isEditing) {
      return;
    }

    final title = _titleController.text;
    final content = _contentController.text;

    if (title.trim().isEmpty && content.trim().isEmpty) {
      return;
    }

    await ref.read(draftServiceProvider).saveDraft(
          title: title,
          content: content,
          status: _status,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      _lastDraftSavedAt = DateTime.now();
    });

    if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('下書きを保存しました')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final content = _contentController.text;
    final postService = ref.read(postServiceProvider);

    try {
      if (_isEditing) {
        await postService.updatePost(
          id: widget.initialPost!.id,
          blogContentId: widget.initialPost!.blogContentId,
          title: _titleController.text,
          content: content,
          status: _status,
          images: _images,
        );
      } else {
        await postService.createPost(
          title: _titleController.text,
          content: content,
          status: _status,
          images: _images,
        );
        await ref.read(draftServiceProvider).clearDraft();
      }

      ref.invalidate(postListProvider);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _stripLegacyImageSummary(String content) {
    return content.replaceFirst(
      RegExp(r'(?:\n\n)?\[画像添付: \d+枚\]\s*$'),
      '',
    );
  }

  Future<void> _pickFromGallery() async {
    if (_isPickingImages) {
      return;
    }

    setState(() {
      _isPickingImages = true;
    });

    final added = await ref.read(imageServiceProvider).pickFromGallery();
    if (!mounted) {
      return;
    }

    var selectedCount = 0;
    setState(() {
      if (added.isNotEmpty) {
        _images
          ..clear()
          ..add(added.first);
        selectedCount = added.length;
      }
      _isPickingImages = false;
    });

    if (selectedCount > 1 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('アイキャッチは1枚のみ設定できます。先頭の1枚を採用しました（$selectedCount枚選択）')),
      );
    }
  }

  Future<void> _pickFromCamera() async {
    if (_isPickingImages) {
      return;
    }

    setState(() {
      _isPickingImages = true;
    });

    final added = await ref.read(imageServiceProvider).pickFromCamera();
    if (!mounted) {
      return;
    }

    setState(() {
      if (added != null) {
        _images
          ..clear()
          ..add(added);
      }
      _isPickingImages = false;
    });
  }

  void _removeImage(String id) {
    setState(() {
      _images.removeWhere((image) => image.id == id);
    });
  }

  String _kbLabel(int bytes) {
    return (bytes / 1024).toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = _isEditing ? '記事編集' : '新規投稿';

    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (!_isEditing && _isDraftLoaded && _lastDraftSavedAt != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '下書き復元済み: ${_lastDraftSavedAt!.month}/${_lastDraftSavedAt!.day} ${_lastDraftSavedAt!.hour}:${_lastDraftSavedAt!.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'タイトル（空欄可）'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(labelText: '本文'),
                minLines: 4,
                maxLines: 10,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '本文は1行以上入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PostStatus>(
                initialValue: _status,
                items: PostStatus.values
                    .map(
                      (status) => DropdownMenuItem<PostStatus>(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _status = value;
                  });
                  _saveDraft(silent: true);
                },
                decoration: const InputDecoration(labelText: '公開状態'),
              ),
              const SizedBox(height: 16),
              Text(
                '画像添付',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'アイキャッチ画像は1枚のみ設定できます',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isPickingImages ? null : _pickFromCamera,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('カメラ'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isPickingImages ? null : _pickFromGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('ライブラリ'),
                  ),
                ],
              ),
              if (_isPickingImages)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
              if (_images.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Text(
                        '選択中: ${_images.length}枚（横にスワイプで全表示）',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    SizedBox(
                      height: 140,
                      child: Scrollbar(
                        controller: _imageScrollController,
                        thumbVisibility: true,
                        child: ListView.separated(
                          controller: _imageScrollController,
                          scrollDirection: Axis.horizontal,
                          itemCount: _images.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final image = _images[index];
                            return SizedBox(
                              width: 180,
                              child: Card(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: image.bytes != null
                                              ? Image.memory(
                                                  image.bytes!,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                )
                                              : Container(
                                                  width: double.infinity,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .surfaceContainerHighest,
                                                  alignment: Alignment.center,
                                                  child: const Icon(
                                                    Icons.image_outlined,
                                                    size: 28,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        image.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                      Text(
                                        image.bytes != null
                                            ? '${_kbLabel(image.originalBytes)}KB -> ${_kbLabel(image.compressedBytes)}KB'
                                            : 'サーバー保存済み画像',
                                        style: Theme.of(context).textTheme.labelSmall,
                                      ),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: IconButton(
                                          visualDensity: VisualDensity.compact,
                                          iconSize: 18,
                                          onPressed: () => _removeImage(image.id),
                                          icon: const Icon(Icons.close),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (!_isEditing) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isSaving ? null : () => _saveDraft(silent: false),
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('下書き保存'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.cloud_upload),
                      label: Text(_isSaving ? '保存中...' : (_isEditing ? '更新保存' : '投稿保存')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
