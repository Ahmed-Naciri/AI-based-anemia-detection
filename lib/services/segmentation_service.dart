import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class SegmentationService {
  static Future<File> segmentHand(File file, {required int width, required int height}) async {
    final bytes = await file.readAsBytes();
    final original = img.decodeImage(bytes);

    if (original == null) {
      throw Exception("Image illisible");
    }

    // Découpe centrée de 227x227
    final x = (original.width - 227) ~/ 2;
    final y = (original.height - 227) ~/ 2;


    final cropped = img.copyCrop(original, x, y, 227, 227);

    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final output = File('${dir.path}/segmented_227x227_$timestamp.png');

    await output.writeAsBytes(img.encodePng(cropped));

    return output;
  }
}
