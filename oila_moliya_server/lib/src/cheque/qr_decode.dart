import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// The text of the QR code in a photo, or null when none could be read.
/// Tries the photo as it is, then smaller, with two ways of telling dark
/// from light.
String? decodeQr(List<int> bytes) {
  final image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) return null;
  final longest = max(image.width, image.height);
  final tries = <img.Image>[
    image,
    if (longest > 1400)
      img.copyResize(
        image,
        width: image.width >= image.height ? 1400 : null,
        height: image.height > image.width ? 1400 : null,
      ),
    if (longest > 800)
      img.copyResize(
        image,
        width: image.width >= image.height ? 800 : null,
        height: image.height > image.width ? 800 : null,
      ),
  ];
  final hints = DecodeHints()..put(DecodeHintType.tryHarder);
  for (final im in tries) {
    final rgba = im
        .convert(numChannels: 4)
        .getBytes(order: img.ChannelOrder.abgr);
    final pixels = rgba.buffer.asInt32List(
      rgba.offsetInBytes,
      rgba.length ~/ 4,
    );
    final source = RGBLuminanceSource(im.width, im.height, pixels);
    for (final bitmap in [
      BinaryBitmap(HybridBinarizer(source)),
      BinaryBitmap(GlobalHistogramBinarizer(source)),
    ]) {
      try {
        return QRCodeReader().decode(bitmap, hints: hints).text;
      } on Object {
        // Not found this way: the next one.
      }
    }
  }
  return null;
}
