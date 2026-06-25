import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:flutter/material.dart';

class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    super.key,
    required this.current,
    required this.onChanged,
  });

  final PostStatus? current;
  final ValueChanged<PostStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('すべて'),
          selected: current == null,
          onSelected: (_) => onChanged(null),
        ),
        ...PostStatus.values.map(
          (status) => ChoiceChip(
            label: Text(status.label),
            selected: current == status,
            onSelected: (_) => onChanged(status),
          ),
        ),
      ],
    );
  }
}
