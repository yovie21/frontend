import 'package:mobile_scanner/mobile_scanner.dart';

/// 1D retail & warehouse barcode formats.
/// Excludes 2D codes (QR, Data Matrix, PDF417, Aztec) so packaging QR codes
/// next to product barcodes are ignored during scanning.
const List<BarcodeFormat> retailBarcodeFormats = <BarcodeFormat>[
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.code93,
  BarcodeFormat.codabar,
  BarcodeFormat.itf,
];

/// Creates a [MobileScannerController] configured for 1D retail barcodes.
MobileScannerController createRetailScannerController({
  bool autoStart = true,
  DetectionSpeed detectionSpeed = DetectionSpeed.noDuplicates,
  int detectionTimeoutMs = 250,
}) {
  return MobileScannerController(
    autoStart: autoStart,
    detectionSpeed: detectionSpeed,
    detectionTimeoutMs: detectionTimeoutMs,
    facing: CameraFacing.back,
    formats: retailBarcodeFormats,
    torchEnabled: false,
  );
}

/// Returns the first non-empty trimmed value from a 1D retail barcode,
/// skipping any 2D/QR codes that may appear in the same camera frame.
String? extractRetailBarcode(BarcodeCapture capture) {
  for (final barcode in capture.barcodes) {
    if (!retailBarcodeFormats.contains(barcode.format)) continue;
    final code = barcode.rawValue?.trim();
    if (code != null && code.isNotEmpty) {
      return code;
    }
  }
  return null;
}
