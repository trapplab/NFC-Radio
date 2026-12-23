import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_radio/config/figures.dart';

void main() {
  test('parse keeps only items of the figures category', () {
    const body = '''
[
  {"Alias":"a2939b6904","Name":"NFC-Radio Triceratops","Price":0.00,
   "ThumbnailUrls":["c4a7_preview.png","other.jpg"],
   "ShopCategoryIds":[1751082,1751984],"IsScheduled":false},
  {"Alias":"f8cb15f026","Name":"Dividenden Top 15 2026",
   "ThumbnailUrls":["x.png"],"ShopCategoryIds":[1079709],"IsScheduled":false},
  {"Alias":"scheduled","Name":"Soon","ThumbnailUrls":[],
   "ShopCategoryIds":[1751984],"IsScheduled":true},
  {"Alias":"noimage","Name":"No image","Price":5.0,"ThumbnailUrls":[],
   "ShopCategoryIds":[1751984]}
]
''';
    final figures = Figures.parse(body);

    expect(figures.map((f) => f.name), ['NFC-Radio Triceratops', 'No image']);
    expect(figures.first.url, 'https://ko-fi.com/s/a2939b6904');
    expect(
      figures.first.imageUrl,
      'https://storage.ko-fi.com/cdn/useruploads/display/c4a7_preview.png',
    );
    expect(figures.last.imageUrl, isNull);
    expect(figures.first.isFree, isTrue);
    expect(figures.last.isFree, isFalse);
  });

  test('parse tolerates unexpected payloads', () {
    expect(Figures.parse('{}'), isEmpty);
    expect(Figures.parse('[1, "x", {"Name": 3}]'), isEmpty);
  });
}
