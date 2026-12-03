import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class IdPhotoCompressor {
  static const int maxBytes = 800 * 1024;

  static Future<Uint8List> compress(Uint8List input) {
    return Isolate.run(() => _compressSync(input));
  }

  static Uint8List _compressSync(Uint8List input) {
    var image = img.decodeImage(input);
    if (image == null) {
      throw const FormatException('Unsupported image');
    }
    image = img.bakeOrientation(image);
    if (image.width > 1600 || image.height > 1600) {
      image = image.width >= image.height
          ? img.copyResize(image, width: 1600)
          : img.copyResize(image, height: 1600);
    }
    var quality = 82;
    var output = Uint8List.fromList(img.encodeJpg(image, quality: quality));
    while (output.length > maxBytes && quality > 35) {
      quality -= 8;
      output = Uint8List.fromList(img.encodeJpg(image, quality: quality));
    }
    if (output.length > maxBytes) {
      image = img.copyResize(image, width: (image.width * 0.75).round());
      output = Uint8List.fromList(img.encodeJpg(image, quality: 60));
    }
    return output;
  }
}
