import 'package:bc_blog_posts_app/services/image_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final imageServiceProvider = Provider<ImageService>((ref) => ImageService());
