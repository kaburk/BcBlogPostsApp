import 'dart:typed_data';

import 'package:bc_blog_posts_app/models/attached_image.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class ImageService {
  ImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<List<AttachedImage>> pickFromGallery() async {
    final files = await _picker.pickMultiImage();
    if (files.isEmpty) {
      return const [];
    }

    final images = <AttachedImage>[];
    for (final file in files) {
      final image = await _processPickedFile(file);
      if (image != null) {
        images.add(image);
      }
    }

    return images;
  }

  Future<AttachedImage?> pickFromCamera() async {
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file == null) {
      return null;
    }
    return _processPickedFile(file);
  }

  Future<AttachedImage?> _processPickedFile(XFile file) async {
    final original = await file.readAsBytes();
    final compressed = await FlutterImageCompress.compressWithList(
      original,
      format: CompressFormat.webp,
      quality: 80,
      keepExif: false,
      minHeight: 1920,
      minWidth: 1920,
    );

    final payload = compressed.isNotEmpty ? compressed : original;

    return AttachedImage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: file.name,
      bytes: Uint8List.fromList(payload),
      originalBytes: original.length,
      compressedBytes: payload.length,
    );
  }
}
