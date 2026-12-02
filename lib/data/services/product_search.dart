import 'dart:convert';

import '../../domain/products/product_info.dart';
import '../../domain/products/product_query.dart';
import 'http_get.dart';
import 'product_lookup.dart';

/// Sucht Produkte nach ihrem Namen. Wird ausschließlich nach ausdrücklicher
/// Aktion des Benutzers (und seiner Zustimmung) aufgerufen; es gehen nur die
/// Suchwörter hinaus. Wirft [ProductLookupException].
abstract interface class ProductSearch {
  Future<List<ProductInfo>> search(String query);
}

/// Namenssuche von Open Food Facts (search.openfoodfacts.org), ohne Anmeldung.
/// Die Regeln der Datenbank erlauben wenige Suchen pro Minute; deshalb sucht
/// die App nur auf Knopfdruck, nie beim Tippen.
class OpenFoodFactsSearch implements ProductSearch {
  OpenFoodFactsSearch({
    Uri? baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 2 * 1024 * 1024,
    String? userAgent,
  }) : baseUrl = baseUrl ?? Uri.parse('https://search.openfoodfacts.org/'),
       userAgent = userAgent ?? appUserAgent;

  static const String fields =
      'code,product_name,product_name_de,generic_name,generic_name_de,brands,'
      'quantity,categories_tags,image_front_url,image_front_small_url';

  /// Treffer, die je Abfrage geholt werden, bevor die App sie sortiert.
  static const int pageSize = 50;

  /// Liefert die erste Abfrage weniger Treffer oder keinen, der zu allen
  /// Wörtern passt, folgt eine zweite, weiter gefasste.
  static const int enoughHits = 3;

  final Uri baseUrl;
  final Duration timeout;
  final int maxBytes;
  final String userAgent;

  @override
  Future<List<ProductInfo>> search(String query) async {
    final words = ProductQuery(query);
    if (words.isEmpty) return const <ProductInfo>[];
    final first = await _fetch(words.primary);
    final ranked = words.rank(first);
    final goodEnough =
        first.length >= enoughHits &&
        ranked.isNotEmpty &&
        words.scoreOf(ranked.first) >= 0.99;
    if (goodEnough || words.relaxed == words.primary) return ranked;
    try {
      return words.rank(<ProductInfo>[
        ...first,
        ...await _fetch(words.relaxed),
      ]);
    } on ProductLookupException {
      // Die ersten Treffer sind besser als eine Fehlermeldung.
      if (ranked.isNotEmpty) return ranked;
      rethrow;
    }
  }

  Future<List<ProductInfo>> _fetch(String q) async {
    final uri = baseUrl
        .resolve('search')
        .replace(
          queryParameters: <String, String>{
            'q': q,
            'langs': 'de,en',
            'page_size': '$pageSize',
            'fields': fields,
          },
        );
    final HttpGetResult result;
    try {
      result = await httpGet(
        uri,
        userAgent: userAgent,
        timeout: timeout,
        maxBytes: maxBytes,
        accept: 'application/json',
        allow: (target) => target.host == baseUrl.host,
      );
    } on HttpGetException catch (e) {
      throw ProductLookupException(switch (e.failure) {
        HttpFailure.offline => ProductLookupError.offline,
        HttpFailure.timeout => ProductLookupError.timeout,
        HttpFailure.secureConnectionFailed =>
          ProductLookupError.secureConnectionFailed,
        HttpFailure.protocol => ProductLookupError.unexpectedResponse,
      });
    }
    if (!result.isOk) {
      throw ProductLookupException(
        result.status == 429
            ? ProductLookupError.rateLimited
            : (result.status >= 500
                  ? ProductLookupError.serverError
                  : ProductLookupError.unexpectedResponse),
        statusCode: result.status,
      );
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(result.bytes, allowMalformed: true));
    } on FormatException {
      throw ProductLookupException(
        ProductLookupError.unexpectedResponse,
        statusCode: result.status,
      );
    }
    final hits = json is Map<String, Object?> ? json['hits'] : null;
    if (hits is! List) {
      throw ProductLookupException(
        ProductLookupError.unexpectedResponse,
        statusCode: result.status,
      );
    }
    return <ProductInfo>[
      for (final hit in hits.whereType<Map<String, Object?>>())
        ?ProductInfo.fromSearchHit(hit),
    ];
  }
}
