import 'package:flutter_test/flutter_test.dart';
import 'package:worldstories_mobile/features/discovery/data/discovery_repository.dart';
import 'package:worldstories_mobile/features/home/data/home_repository.dart';

Map<String, dynamic> _card(String slug) => {'title': 'Story $slug', 'slug': slug};

void main() {
  test('builds Discover data from the current backend responses', () {
    final data = DiscoverData.fromResponses(
      discover: {
        'trending': [
          {'story': _card('a'), 'readers': 5},
        ],
        'hidden_gems': [
          {'story': _card('b'), 'reason': 'Loved by readers'},
        ],
        'just_added': [
          {'story': _card('c'), 'format': 'listen'},
        ],
      },
      facets: {
        'genres': [
          {'id': 1, 'slug': 'gothic', 'name': 'Gothic', 'count': 4},
        ],
        'categories': [
          {'id': 2, 'slug': 'novel', 'name': 'Novel', 'count': 9},
        ],
        'types': [
          {'id': 3, 'name': 'Short Story', 'count': 8},
        ],
      },
      mostViewed: [StorySummary.fromJson(_card('d'))],
      highestRated: [StorySummary.fromJson(_card('e'))],
    );

    expect(data.genres.single.name, 'Gothic');
    expect(data.genres.single.count, 4);
    expect(data.storyTypes.single.name, 'Short Story');
    expect(data.storyTypes.single.count, 8);
    expect(data.categories.single.id, 2);
    expect(data.newReleases.single.slug, 'c');
    expect(data.hiddenGems.single.slug, 'b');
    expect(data.mostViewed.single.slug, 'd');
    expect(data.highestRated.single.slug, 'e');
  });

  test('missing Discover keys give empty sections instead of throwing', () {
    final data = DiscoverData.fromResponses(
      discover: {},
      facets: {},
      mostViewed: const [],
      highestRated: const [],
    );
    expect(data.genres, isEmpty);
    expect(data.storyTypes, isEmpty);
    expect(data.newReleases, isEmpty);
    expect(data.hiddenGems, isEmpty);
  });

  test('builds Trending data from the discover response', () {
    final data = TrendingData.fromResponses(
      discover: {
        'trending': [
          {'story': _card('t1'), 'readers': 12, 'window_days': 7},
          {'story': _card('t2'), 'readers': 9, 'window_days': 7},
        ],
      },
      mostViewed: const [],
      highestRated: const [],
    );
    expect(data.trendingNow.map((s) => s.slug), ['t1', 't2']);
    expect(TrendingData.fromResponses(
      discover: {},
      mostViewed: const [],
      highestRated: const [],
    ).trendingNow, isEmpty);
  });

  test('parses story map country totals', () {
    final data = StoryMapData.fromJson({
      'total_stories': 4,
      'countries': [
        {'code': 'NP', 'name': 'Nepal', 'stories_count': 2},
      ],
    });
    expect(data.totalStories, 4);
    expect(data.countries.single.code, 'NP');
  });
}
