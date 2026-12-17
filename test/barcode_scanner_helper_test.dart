import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/barcode_scanner_helper.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  test('retailBarcodeFormats excludes 2D codes and includes common retail 1D formats', () {
    expect(retailBarcodeFormats, isNot(contains(BarcodeFormat.qrCode)));
    expect(retailBarcodeFormats, isNot(contains(BarcodeFormat.dataMatrix)));
    expect(retailBarcodeFormats, isNot(contains(BarcodeFormat.pdf417)));
    expect(retailBarcodeFormats, isNot(contains(BarcodeFormat.aztec)));
    expect(
      retailBarcodeFormats,
      containsAll(<BarcodeFormat>[
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
      ]),
    );
  });

  test('extractRetailBarcode ignores QR code and picks adjacent 1D barcode', () {
    const capture = BarcodeCapture(
      barcodes: <Barcode>[
        Barcode(
          format: BarcodeFormat.qrCode,
          rawValue: 'https://cek-bpom.example/qr/123',
        ),
        Barcode(
          format: BarcodeFormat.ean13,
          rawValue: ' 8999999000123 ',
        ),
      ],
    );

    expect(extractRetailBarcode(capture), '8999999000123');
  });

  test('extractRetailBarcode returns null when frame only has 2D or blank barcodes', () {
    const capture = BarcodeCapture(
      barcodes: <Barcode>[
        Barcode(format: BarcodeFormat.qrCode, rawValue: 'https://promo.example'),
        Barcode(format: BarcodeFormat.ean13, rawValue: '   '),
        Barcode(format: BarcodeFormat.dataMatrix, rawValue: 'DM123'),
      ],
    );

    expect(extractRetailBarcode(capture), isNull);
  });
}
