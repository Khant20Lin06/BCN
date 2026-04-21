import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

const String _receiptRegularFontAsset =
    'google_fonts/NotoSansMyanmar-Regular.ttf';
const String _receiptBoldFontAsset =
    'google_fonts/NotoSansMyanmar-SemiBold.ttf';

Future<pw.Font> loadReceiptRegularFont() async {
  return pw.Font.ttf(await rootBundle.load(_receiptRegularFontAsset));
}

Future<pw.Font> loadReceiptBoldFont() async {
  return pw.Font.ttf(await rootBundle.load(_receiptBoldFontAsset));
}
