import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../../../core/api_exception.dart';
import '../../home/data/home_repository.dart';

List<StorySummary> _storyRows(Object? raw) => (raw as List? ?? const [])
    .map(
      (item) => StorySummary.fromJson(Map<String, dynamic>.from(item as Map)),
    )
    .toList();

/// Rows shaped `{"story": {...}, ...}` (trending, hidden gems, just added).
List<StorySummary> _nestedStories(Object? raw) => [
  for (final item in raw as List? ?? const [])
    if (item is Map && item['story'] is Map)
      StorySummary.fromJson(Map<String, dynamic>.from(item['story'] as Map)),
];

final class NamedFacet {
  const NamedFacet({
    required this.id,
    required this.name,
    required this.slug,
    required this.count,
  });
  final int id;
  final String name;
  final String slug;
  final int count;
  factory NamedFacet.fromJson(Map<String, dynamic> json) => NamedFacet(
    id: json['id'] as int? ?? 0,
    name: json['name'] as String,
    slug: json['slug'] as String? ?? '',
    count: json['count'] as int? ?? json['stories_count'] as int? ?? 0,
  );
}

List<NamedFacet> _facets(Object? raw) => (raw as List? ?? const [])
    .map((item) => NamedFacet.fromJson(Map<String, dynamic>.from(item as Map)))
    .toList();

final class DiscoverData {
  const DiscoverData({
    required this.genres,
    required this.categories,
    required this.storyTypes,
    required this.mostViewed,
    required this.highestRated,
    required this.newReleases,
    required this.hiddenGems,
  });
  final List<NamedFacet> genres;
  final List<NamedFacet> categories;
  final List<NamedFacet> storyTypes;
  final List<StorySummary> mostViewed;
  final List<StorySummary> highestRated;
  final List<StorySummary> newReleases;
  final List<StorySummary> hiddenGems;

  /// Builds the Discover screen from the current backend responses:
  /// `GET discover/` (just_added, hidden_gems), `GET stories/facets/`
  /// (genres, categories, types with counts) and two `stories/` lists sorted
  /// by views and rating. Every list is optional, so a missing key gives an
  /// empty section instead of an error.
  factory DiscoverData.fromResponses({
    required Map<String, dynamic> discover,
    required Map<String, dynamic> facets,
    required List<StorySummary> mostViewed,
    required List<StorySummary> highestRated,
  }) => DiscoverData(
    genres: _facets(facets['genres']),
    categories: _facets(facets['categories']),
    storyTypes: _facets(facets['types']),
    mostViewed: mostViewed,
    highestRated: highestRated,
    newReleases: _nestedStories(discover['just_added']),
    hiddenGems: _nestedStories(discover['hidden_gems']),
  );
}

final class TrendingData {
  const TrendingData({
    required this.trendingNow,
    required this.mostViewed,
    required this.highestRated,
  });
  final List<StorySummary> trendingNow;
  final List<StorySummary> mostViewed;
  final List<StorySummary> highestRated;

  factory TrendingData.fromResponses({
    required Map<String, dynamic> discover,
    required List<StorySummary> mostViewed,
    required List<StorySummary> highestRated,
  }) => TrendingData(
    trendingNow: _nestedStories(discover['trending']),
    mostViewed: mostViewed,
    highestRated: highestRated,
  );
}

final class CountrySummary {
  const CountrySummary({
    required this.code,
    required this.name,
    required this.count,
  });
  final String code;
  final String name;
  final int count;
  factory CountrySummary.fromJson(Map<String, dynamic> json) => CountrySummary(
    code: json['code'] as String,
    name: json['name'] as String,
    count: json['stories_count'] as int,
  );
}

final class StoryMapData {
  const StoryMapData({required this.countries, required this.totalStories});
  final List<CountrySummary> countries;
  final int totalStories;
  factory StoryMapData.fromJson(Map<String, dynamic> json) => StoryMapData(
    countries: (json['countries'] as List)
        .map(
          (item) =>
              CountrySummary.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    totalStories: json['total_stories'] as int,
  );
}

final class DiscoveryRepository {
  const DiscoveryRepository(this._client);
  final ApiClient _client;

  Future<Map<String, dynamic>> _json(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      return response.data!;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<StorySummary>> _top(String sort) async => _storyRows(
    (await _json('stories/', query: {'sort': sort, 'page_size': 12}))['results'],
  );

  Future<DiscoverData> discover() async {
    final (discover, facets, mostViewed, highestRated) = await (
      _json('discover/'),
      _json('stories/facets/'),
      _top('views'),
      _top('rating'),
    ).wait;
    return DiscoverData.fromResponses(
      discover: discover,
      facets: facets,
      mostViewed: mostViewed,
      highestRated: highestRated,
    );
  }

  Future<TrendingData> trending() async {
    final (discover, mostViewed, highestRated) = await (
      _json('discover/'),
      _top('views'),
      _top('rating'),
    ).wait;
    return TrendingData.fromResponses(
      discover: discover,
      mostViewed: mostViewed,
      highestRated: highestRated,
    );
  }

  Future<StoryMapData> storyMap() async =>
      StoryMapData.fromJson(await _json('story-map/'));
}
