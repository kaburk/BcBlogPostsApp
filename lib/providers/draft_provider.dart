import 'package:bc_blog_posts_app/services/draft_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final draftServiceProvider = Provider<DraftService>((ref) => DraftService());
