import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'social_links.dart';

class Figure {
  final String name;
  final String url;
  final String? imageUrl;
  final bool isFree;

  const Figure({
    required this.name,
    required this.url,
    this.imageUrl,
    this.isFree = false,
  });
}

class Figures {
  static const String shopUrl = '${SocialLinks.koFi}/shop/nfc_radio';
  static const String _itemsUrl =
      'https://ko-fi.com/Shop/LoadShopItems?pageId=M4M81TVLMP';
  static const String _imageBaseUrl =
      'https://storage.ko-fi.com/cdn/useruploads/display/';
  static const int figuresCategoryId = 1751984;

  static List<Figure>? cached;

  const Figures();

  static Future<List<Figure>> fetch() async {
    final response = await http
        .get(Uri.parse(_itemsUrl))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Failed to load figures: ${response.statusCode}');
    }
    final figures = parse(response.body);
    cached = figures;
    return figures;
  }

  @visibleForTesting
  static List<Figure> parse(String body) {
    final decoded = json.decode(body);
    if (decoded is! List) return const [];
    final figures = <Figure>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final categories = item['ShopCategoryIds'];
      if (categories is! List || !categories.contains(figuresCategoryId)) {
        continue;
      }
      if (item['IsScheduled'] == true) continue;
      final alias = item['Alias'];
      final name = item['Name'];
      if (alias is! String || alias.isEmpty || name is! String) continue;
      final price = item['Price'];
      final thumbnails = item['ThumbnailUrls'];
      final thumbnail = thumbnails is List && thumbnails.isNotEmpty
          ? thumbnails.first
          : null;
      figures.add(
        Figure(
          name: name,
          url: 'https://ko-fi.com/s/${Uri.encodeComponent(alias)}',
          imageUrl: thumbnail is String && thumbnail.isNotEmpty
              ? '$_imageBaseUrl${Uri.encodeComponent(thumbnail)}'
              : null,
          isFree: price is num && price <= 0,
        ),
      );
    }
    return figures;
  }
}
