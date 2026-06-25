import 'dart:typed_data';

class AttachedImage {
  const AttachedImage({
    required this.id,
    required this.name,
    this.bytes,
    required this.originalBytes,
    required this.compressedBytes,
    this.serverPath,
  });

  final String id;
  final String name;
  final Uint8List? bytes;
  final int originalBytes;
  final int compressedBytes;
  final String? serverPath;

  bool get isLocal => bytes != null;

  AttachedImage copyWith({
    String? id,
    String? name,
    Uint8List? bytes,
    int? originalBytes,
    int? compressedBytes,
    String? serverPath,
  }) {
    return AttachedImage(
      id: id ?? this.id,
      name: name ?? this.name,
      bytes: bytes ?? this.bytes,
      originalBytes: originalBytes ?? this.originalBytes,
      compressedBytes: compressedBytes ?? this.compressedBytes,
      serverPath: serverPath ?? this.serverPath,
    );
  }
}
