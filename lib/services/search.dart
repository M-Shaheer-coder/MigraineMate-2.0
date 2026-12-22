import 'dart:convert';
import 'package:http/http.dart' as http;

/// External queries are opt-in. This service never reads the diary.
class Paper {
  final String title, journal, year;
  final Uri link;
  const Paper(this.title, this.journal, this.year, this.link);
  static List<Paper> parse(String body) {
    final json = jsonDecode(body);
    final results = json['resultList']?['result'] as List? ?? [];
    return [
      for (final item in results.whereType<Map>())
        if (item['title'] is String &&
            item['id'] != null &&
            item['source'] != null)
          Paper(
              (item['title'] as String).replaceAll(RegExp('<[^>]*>'), ''),
              item['journalTitle']?.toString() ?? 'Europe PMC',
              item['pubYear']?.toString() ?? '',
              Uri(scheme: 'https', host: 'europepmc.org', pathSegments: [
                'article',
                '${item['source']}',
                '${item['id']}'
              ]))
    ];
  }

  static Future<List<Paper>> find(String query) async {
    final url = Uri.https('www.ebi.ac.uk', '/europepmc/webservices/rest/search',
        {'query': query, 'format': 'json', 'pageSize': '5'});
    final res = await http.get(url).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw const FormatException();
    return parse(utf8.decode(res.bodyBytes));
  }
}
