import 'dart:typed_data';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class PhotoPicker {
  static const int _maxBytes = 550 * 1024;

  final ImagePicker _picker = ImagePicker();

  Future<Uint8List?> pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file == null) return null;
    final original = await file.readAsBytes();

    for (final (size, quality) in [(1000, 65), (800, 50), (650, 40)]) {
      final compressed = await FlutterImageCompress.compressWithList(
        original,
        minWidth: size,
        minHeight: size,
        quality: quality,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (compressed.isNotEmpty && compressed.length <= _maxBytes) {
        return compressed;
      }
    }

    throw Exception('Fotografija je prevelika. Poskusi z drugo fotografijo.');
  }
}
