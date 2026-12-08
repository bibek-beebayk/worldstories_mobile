import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../../../core/api_exception.dart';
import '../../home/data/home_repository.dart';

String eraDisplayLabel(String era) => switch (era.trim().toLowerCase()) {
  'ancient' => 'Ancient',
  'pre_1800' => 'Before 1800',
  '1800s' => '1800s',
  '1900s' => '1900s',
  'contemporary' => 'Contemporary',
  final other => other,
};

String sortDisplayLabel(String sort) => switch (sort) {
  'titles' => 'Most stories',
  'popular' => 'Most read this month',
  _ => 'A to Z',
};

String authorAvatarInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final first = parts.first;
    return first.substring(0, first.length.clamp(1, 2)).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

List<({String letter, List<AuthorSummary> authors})> groupAuthorsByLetter(
  List<AuthorSummary> authors,
) {
  final grouped = <String, List<AuthorSummary>>{};
  for (final author in authors) {
    final letter = author.initialLetter;
    (grouped[letter] ??= <AuthorSummary>[]).add(author);
  }
  return [
    for (final entry in grouped.entries)
      (letter: entry.key, authors: entry.value),
  ];
}

final class AuthorSummary {
  const AuthorSummary({
    required this.id,
    required this.slug,
    required this.name,
    this.sortName = '',
    this.bio = '',
    this.image,
    this.yearsLabel = '',
    this.country = '',
    this.countryLabel = '',
    this.era = '',
    this.knownFor = '',
    this.isTraditional = false,
    this.storiesCount = 0,
    this.hasAudio = false,
    this.hasVideo = false,
    this.hasReadAlong = false,
  });

  final int id;
  final String slug;
  final String name;
  final String sortName;
  final String bio;
  final String? image;
  final String yearsLabel;
  final String country;
  final String countryLabel;
  final String era;
  final String knownFor;
  final bool isTraditional;
  final int storiesCount;
  final bool hasAudio;
  final bool hasVideo;
  final bool hasReadAlong;

  String get routeKey => slug.isNotEmpty ? slug : '$id';

  String get sortKey => (sortName.trim().isNotEmpty ? sortName : name).trim();

  String get initialLetter {
    final key = sortKey;
    if (key.isEmpty) return '#';
    final ch = key[0].toUpperCase();
    return RegExp(r'^[A-Z]$').hasMatch(ch) ? ch : '#';
  }

  factory AuthorSummary.fromJson(Map<String, dynamic> json) {
    final formats = json['formats'] is Map
        ? Map<String, dynamic>.from(json['formats'] as Map)
        : const <String, dynamic>{};

    final rawImage = json['image'] as String?;
    return AuthorSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: (json['slug'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim().isNotEmpty
          ? (json['name'] as String).trim()
          : 'Unknown author',
      sortName: (json['sort_name'] as String? ?? '').trim(),
      bio: (json['bio'] as String? ?? '').trim(),
      image: rawImage != null && rawImage.trim().isNotEmpty
          ? rawImage.trim()
          : null,
      yearsLabel: (json['years_label'] as String? ?? '').trim(),
      country: (json['country'] as String? ?? '').trim(),
      countryLabel: (json['country_label'] as String? ?? '').trim(),
      era: (json['era'] as String? ?? '').trim(),
      knownFor: (json['known_for'] as String? ?? '').trim(),
      isTraditional: json['is_traditional'] as bool? ?? false,
      storiesCount:
          (json['stories_count'] as num?)?.toInt() ??
          (json['published_stories_count'] as num?)?.toInt() ??
          (json['titles_count'] as num?)?.toInt() ??
          0,
      hasAudio:
          formats['audio'] as bool? ??
          json['has_audio_format'] as bool? ??
          false,
      hasVideo:
          formats['video'] as bool? ??
          json['has_video_format'] as bool? ??
          false,
      hasReadAlong:
          formats['read_along'] as bool? ??
          json['has_read_along_format'] as bool? ??
          false,
    );
  }
}

final class AuthorStory {
  const AuthorStory({
    required this.story,
    this.hasAudio = false,
    this.hasVideo = false,
    this.hasReadAlong = false,
    this.hasText,
    this.readingTimeMinutes,
  });

  final StorySummary story;
  final bool hasAudio;
  final bool hasVideo;
  final bool hasReadAlong;
  final bool? hasText;
  final int? readingTimeMinutes;

  bool get hasReadableText => hasText ?? true;

  factory AuthorStory.fromJson(Map<String, dynamic> json) => AuthorStory(
    story: StorySummary.fromJson(json),
    hasAudio: json['has_audio'] as bool? ?? false,
    hasVideo: json['has_video'] as bool? ?? false,
    hasReadAlong: json['has_read_along'] as bool? ?? false,
    hasText: json['has_text'] as bool?,
    readingTimeMinutes: (json['reading_time_minutes'] as num?)?.toInt(),
  );
}

final class AuthorDetail {
  const AuthorDetail({required this.author, required this.stories});

  final AuthorSummary author;
  final List<AuthorStory> stories;

  int get audiobooksCount => stories.where((s) => s.hasAudio).length;
  int get videosCount => stories.where((s) => s.hasVideo).length;

  factory AuthorDetail.fromJson(Map<String, dynamic> json) => AuthorDetail(
    author: AuthorSummary.fromJson(json),
    stories: [
      for (final item in json['stories'] as List? ?? const [])
        if (item is Map) AuthorStory.fromJson(Map<String, dynamic>.from(item)),
    ],
  );
}

final class AuthorCountryCount {
  const AuthorCountryCount({
    required this.country,
    required this.label,
    required this.count,
  });

  final String country;
  final String label;
  final int count;

  factory AuthorCountryCount.fromJson(Map<String, dynamic> json) {
    final code = (json['country'] as String? ?? '').trim();
    final label = (json['label'] as String? ?? '').trim();
    return AuthorCountryCount(
      country: code,
      label: label.isNotEmpty ? label : code,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

final class AuthorEraCount {
  const AuthorEraCount({required this.era, required this.count});

  final String era;
  final int count;

  String get label => eraDisplayLabel(era);

  factory AuthorEraCount.fromJson(Map<String, dynamic> json) => AuthorEraCount(
    era: (json['era'] as String? ?? '').trim(),
    count: (json['count'] as num?)?.toInt() ?? 0,
  );
}

final class AuthorsOverview {
  const AuthorsOverview({
    required this.featured,
    required this.letters,
    required this.countries,
    required this.eras,
    required this.traditionalCount,
  });

  final List<AuthorSummary> featured;
  final List<String> letters;
  final List<AuthorCountryCount> countries;
  final List<AuthorEraCount> eras;
  final int traditionalCount;

  factory AuthorsOverview.fromJson(Map<String, dynamic> json) =>
      AuthorsOverview(
        featured: [
          for (final item in json['featured'] as List? ?? const [])
            if (item is Map)
              AuthorSummary.fromJson(Map<String, dynamic>.from(item)),
        ],
        letters: [
          for (final item in json['letters'] as List? ?? const [])
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ],
        countries: [
          for (final item in json['countries'] as List? ?? const [])
            if (item is Map)
              AuthorCountryCount.fromJson(Map<String, dynamic>.from(item)),
        ],
        eras: [
          for (final item in json['eras'] as List? ?? const [])
            if (item is Map)
              AuthorEraCount.fromJson(Map<String, dynamic>.from(item)),
        ],
        traditionalCount: (json['traditional_count'] as num?)?.toInt() ?? 0,
      );
}

final class AuthorsPage {
  const AuthorsPage({
    required this.results,
    required this.page,
    required this.pages,
    required this.totalCount,
    this.hasNext = false,
  });

  final List<AuthorSummary> results;
  final int page;
  final int pages;
  final int totalCount;
  final bool hasNext;

  factory AuthorsPage.fromJson(
    Map<String, dynamic> json, {
    int requestedPage = 1,
    int pageSize = 24,
  }) {
    final results = [
      for (final item in json['results'] as List? ?? const [])
        if (item is Map)
          AuthorSummary.fromJson(Map<String, dynamic>.from(item)),
    ];

    if (json['pagination'] is Map) {
      final pagination = Map<String, dynamic>.from(json['pagination'] as Map);
      final page = (pagination['page'] as num?)?.toInt() ?? requestedPage;
      final pages = (pagination['pages'] as num?)?.toInt() ?? 1;
      final total =
          (pagination['total'] as num?)?.toInt() ??
          (pagination['count'] as num?)?.toInt() ??
          results.length;
      return AuthorsPage(
        results: results,
        page: page,
        pages: pages < 1 ? 1 : pages,
        totalCount: total,
        hasNext: page < pages,
      );
    }

    final count = (json['count'] as num?)?.toInt() ?? results.length;
    final hasNext = json['next'] != null;
    final computedPages = count == 0
        ? 1
        : ((count + pageSize - 1) ~/ pageSize).clamp(1, 9999);
    return AuthorsPage(
      results: results,
      page: requestedPage,
      pages: computedPages,
      totalCount: count,
      hasNext: hasNext,
    );
  }
}

final class TraditionalTalesPage {
  const TraditionalTalesPage({
    required this.results,
    required this.page,
    required this.pages,
    required this.totalCount,
    this.hasNext = false,
  });

  final List<AuthorStory> results;
  final int page;
  final int pages;
  final int totalCount;
  final bool hasNext;

  factory TraditionalTalesPage.fromJson(
    Map<String, dynamic> json, {
    int requestedPage = 1,
    int pageSize = 24,
  }) {
    final results = [
      for (final item in json['results'] as List? ?? const [])
        if (item is Map) AuthorStory.fromJson(Map<String, dynamic>.from(item)),
    ];

    if (json['pagination'] is Map) {
      final pagination = Map<String, dynamic>.from(json['pagination'] as Map);
      final page = (pagination['page'] as num?)?.toInt() ?? requestedPage;
      final pages = (pagination['pages'] as num?)?.toInt() ?? 1;
      final total =
          (pagination['total'] as num?)?.toInt() ??
          (pagination['count'] as num?)?.toInt() ??
          results.length;
      return TraditionalTalesPage(
        results: results,
        page: page,
        pages: pages < 1 ? 1 : pages,
        totalCount: total,
        hasNext: page < pages,
      );
    }

    final count = (json['count'] as num?)?.toInt() ?? results.length;
    final hasNext = json['next'] != null;
    final computedPages = count == 0
        ? 1
        : ((count + pageSize - 1) ~/ pageSize).clamp(1, 9999);
    return TraditionalTalesPage(
      results: results,
      page: requestedPage,
      pages: computedPages,
      totalCount: count,
      hasNext: hasNext,
    );
  }
}

final class AuthorsQuery {
  const AuthorsQuery({
    this.q = '',
    this.letter = '',
    this.country = '',
    this.era = '',
    this.genre = '',
    this.sort = 'az',
    this.page = 1,
  });

  final String q;
  final String letter;
  final String country;
  final String era;
  final String genre;
  final String sort;
  final int page;

  bool get hasActiveFilters =>
      q.trim().isNotEmpty ||
      letter.trim().isNotEmpty ||
      country.trim().isNotEmpty ||
      era.trim().isNotEmpty ||
      genre.trim().isNotEmpty;

  AuthorsQuery copyWith({
    String? q,
    String? letter,
    String? country,
    String? era,
    String? genre,
    String? sort,
    int? page,
  }) => AuthorsQuery(
    q: q ?? this.q,
    letter: letter ?? this.letter,
    country: country ?? this.country,
    era: era ?? this.era,
    genre: genre ?? this.genre,
    sort: sort ?? this.sort,
    page: page ?? this.page,
  );

  Map<String, dynamic> toParameters() => {
    if (q.trim().isNotEmpty) 'q': q.trim(),
    if (letter.trim().isNotEmpty) 'letter': letter.trim(),
    if (country.trim().isNotEmpty) 'country': country.trim(),
    if (era.trim().isNotEmpty) 'era': era.trim(),
    if (genre.trim().isNotEmpty) 'genre': genre.trim(),
    if (sort.isNotEmpty) 'sort': sort,
    'page': page,
  };

  @override
  bool operator ==(Object other) =>
      other is AuthorsQuery &&
      other.q == q &&
      other.letter == letter &&
      other.country == country &&
      other.era == era &&
      other.genre == genre &&
      other.sort == sort &&
      other.page == page;

  @override
  int get hashCode => Object.hash(q, letter, country, era, genre, sort, page);
}

final class AuthorsRepository {
  const AuthorsRepository(this._client);
  final ApiClient _client;

  Future<AuthorsOverview> fetchOverview() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'authors/overview/',
      );
      return AuthorsOverview.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AuthorsPage> fetchAuthors({
    String q = '',
    String letter = '',
    String country = '',
    String era = '',
    String genre = '',
    String sort = 'az',
    int page = 1,
  }) async {
    final query = AuthorsQuery(
      q: q,
      letter: letter,
      country: country,
      era: era,
      genre: genre,
      sort: sort,
      page: page,
    );
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'authors/',
        queryParameters: query.toParameters(),
      );
      return AuthorsPage.fromJson(
        response.data ?? const {},
        requestedPage: page,
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AuthorDetail> fetchAuthor(String slugOrId) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'authors/${Uri.encodeComponent(slugOrId)}/',
      );
      return AuthorDetail.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<TraditionalTalesPage> fetchTraditionalTales({int page = 1}) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'stories/',
        queryParameters: {'traditional': '1', 'page': page},
      );
      return TraditionalTalesPage.fromJson(
        response.data ?? const {},
        requestedPage: page,
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
