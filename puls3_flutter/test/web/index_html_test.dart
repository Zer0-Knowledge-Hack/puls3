import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Link previews and search engines read `web/index.html` without running the
/// app, so its tags and its text are checked here (#610).
void main() {
  const origin = 'https://puls3.org';
  final html = File('web/index.html').readAsStringSync();

  String? meta(String key) => RegExp(
    '<meta (?:property|name)="${RegExp.escape(key)}"\\s+content="([^"]*)">',
  ).firstMatch(html)?.group(1);

  final title = RegExp(r'<title>([^<]*)</title>').firstMatch(html)?.group(1);

  test('has a title, a description and a canonical URL', () {
    expect(title, isNotNull);
    expect(title!.length, inInclusiveRange(20, 60));
    expect(meta('description')!.length, inInclusiveRange(70, 160));
    expect(html, contains('<link rel="canonical" href="$origin/">'));
  });

  test('the app and the web manifest use the same message', () {
    // The app replaces the page title when it starts.
    final texts = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync());
    expect((texts as Map<String, dynamic>)['appTitle'], title);
    final manifest = jsonDecode(File('web/manifest.json').readAsStringSync());
    expect(
      (manifest as Map<String, dynamic>)['description'],
      meta('description'),
    );
  });

  test('has the Open Graph and Twitter Card tags', () {
    expect(meta('og:type'), 'website');
    expect(meta('og:site_name'), 'puls3');
    expect(meta('og:url'), '$origin/');
    expect(meta('og:title'), title);
    expect(meta('og:description'), meta('description'));
    expect(meta('og:image:alt'), isNotEmpty);
    // X showed no card while only twitter:card was set, so nothing is left to
    // its fallback to the og:* values.
    expect(meta('twitter:card'), 'summary_large_image');
    for (final name in ['title', 'description', 'image', 'image:alt']) {
      expect(meta('twitter:$name'), meta('og:$name'), reason: name);
    }
  });

  test('names a social image that exists with the declared size', () {
    final image = meta('og:image')!;
    expect(image, startsWith('$origin/'));
    final file = File('web/${image.substring(origin.length + 1)}');
    expect(file.existsSync(), isTrue, reason: 'missing ${file.path}');

    // PNG: the IHDR chunk holds the width and the height at bytes 16 to 23.
    final header = file.readAsBytesSync().buffer.asByteData(0, 24);
    expect(header.getUint32(0), 0x89504E47);
    expect('${header.getUint32(16)}', meta('og:image:width'));
    expect('${header.getUint32(20)}', meta('og:image:height'));
  });

  test('has structured data that parses and matches the page', () {
    final json = RegExp(
      r'<script type="application/ld\+json">(.*?)</script>',
      dotAll: true,
    ).firstMatch(html)!.group(1)!;
    final data = jsonDecode(json) as Map<String, dynamic>;
    expect(data['@context'], 'https://schema.org');
    final graph = (data['@graph'] as List).cast<Map<String, dynamic>>();
    expect(
      [for (final node in graph) node['@type']],
      ['Organization', 'WebSite'],
    );
    expect(graph.last['description'], meta('description'));
  });

  test('says what puls3 is, and its status, without running the app', () {
    final text = RegExp(
      r'<main id="p3-about">(.*?)</main>',
      dotAll: true,
    ).firstMatch(html)!.group(1)!;
    expect(text, contains('<h1>'));
    expect(text, contains('testnet'));
    expect(text, contains('https://github.com/Zer0-Knowledge-Hack/puls3'));
    // Without JavaScript nothing removes the loader, so it must not show.
    expect(
      RegExp(
        r'<noscript>\s*<style>(.*?)</style>',
        dotAll: true,
      ).firstMatch(html)!.group(1),
      contains('#p3-loader { display: none; }'),
    );
  });

  test('robots.txt allows crawlers and names the sitemap', () {
    final robots = File('web/robots.txt').readAsStringSync();
    expect(robots, contains('User-agent: *'));
    expect(robots, isNot(matches(RegExp(r'^Disallow: /', multiLine: true))));
    expect(robots, contains('Sitemap: $origin/sitemap.xml'));
  });

  test('sitemap.xml lists the canonical URL and no app route with a #', () {
    final sitemap = File('web/sitemap.xml').readAsStringSync();
    final urls = [
      for (final m in RegExp('<loc>([^<]*)</loc>').allMatches(sitemap))
        m.group(1)!,
    ];
    expect(urls, contains('$origin/'));
    expect(urls.where((url) => url.contains('#')), isEmpty);
  });
}
