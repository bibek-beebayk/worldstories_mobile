import 'package:flutter_test/flutter_test.dart';
import 'package:worldstories_mobile/features/story/data/story_detail_repository.dart';
import 'package:worldstories_mobile/features/story/domain/story_detail_mode.dart';

StoryDetail _makeStory({
  List<StoryChapter> chapters = const [],
  List<StoryMedia> audios = const [],
  List<StoryMedia> videos = const [],
  String summary = '',
  String? pdfFile,
  String? epubFile,
  double? audioTotalSeconds,
}) => StoryDetail(
  title: 'Test Story',
  slug: 'test-story',
  about: '',
  summary: summary,
  storyType: 'Fiction',
  language: 'en',
  coverImage: null,
  author: 'Author',
  authorDetails: null,
  publishedLabel: null,
  rating: 4.5,
  views: 10,
  isFavorite: false,
  favoritesCount: 0,
  reviewsCount: 0,
  pdfFile: pdfFile,
  epubFile: epubFile,
  chapters: chapters,
  audios: audios,
  videos: videos,
  audioTotalSeconds: audioTotalSeconds,
  tags: const [],
  themes: const [],
  similarStories: const [],
);

void main() {
  test('parses story detail media and taxonomy lists', () {
    final story = StoryDetail.fromJson({
      'title': 'The Raven',
      'slug': 'the-raven',
      'story_type': 'Poetry',
      'language': 'en',
      'rating': 4.7,
      'views': 12,
      'author': {
        'name': 'Edgar Allan Poe',
        'bio': 'American writer and poet.',
        'image': 'https://example.com/poe.jpg',
        'stories_count': 4,
      },
      'chapters': [
        {'title': 'The Raven', 'slug': 'the-raven', 'order': 1},
      ],
      'audios': [
        {'title': 'Audio', 'slug': 'audio', 'duration_seconds': 245.5},
      ],
      'audio_total_seconds': 245.5,
      'videos': [],
      'tags': [
        {'name': 'Gothic'},
      ],
      'themes': [
        {'name': 'Grief'},
      ],
      'similar_stories': [],
    });
    expect(story.author, 'Edgar Allan Poe');
    expect(story.authorDetails?.bio, 'American writer and poet.');
    expect(story.authorDetails?.storiesCount, 4);
    expect(story.chapters.single.order, 1);
    expect(story.audios.single.durationSeconds, 245.5);
    expect(story.audioTotalSeconds, 245.5);
    expect(story.tags, ['Gothic']);
  });

  test(
    'computes audioTotalSeconds from audios when field is missing or null',
    () {
      final computed = StoryDetail.fromJson({
        'title': 'Legacy API',
        'slug': 'legacy-api',
        'audios': [
          {'title': 'Ch 1', 'slug': 'ch-1', 'duration_seconds': 120},
          {'title': 'Ch 2', 'slug': 'ch-2', 'duration_seconds': 180.5},
          {'title': 'Ch 3', 'slug': 'ch-3', 'duration_seconds': null},
        ],
      });
      expect(computed.audioTotalSeconds, 300.5);

      final noneKnown = StoryDetail.fromJson({
        'title': 'No Durations',
        'slug': 'no-durations',
        'audio_total_seconds': null,
        'audios': [
          {'title': 'Ch 1', 'slug': 'ch-1'},
        ],
      });
      expect(noneKnown.audios.single.durationSeconds, isNull);
      expect(noneKnown.audioTotalSeconds, isNull);
    },
  );

  test('parses video aspect ratios and falls back to widescreen', () {
    expect(
      StoryMedia.fromJson({
        'title': 'Portrait video',
        'slug': 'portrait-video',
        'aspect_ratio': '9:16',
      }).aspectRatio,
      closeTo(9 / 16, 0.001),
    );
    expect(
      StoryMedia.fromJson({
        'title': 'Measured video',
        'slug': 'measured-video',
        'width': 1920,
        'height': 1080,
      }).aspectRatio,
      closeTo(16 / 9, 0.001),
    );
    expect(
      StoryMedia.fromJson({
        'title': 'Legacy video',
        'slug': 'legacy-video',
      }).aspectRatio,
      closeTo(16 / 9, 0.001),
    );
  });

  group('StoryDetailMode.parse', () {
    test(
      'parses known query values case-insensitively and returns null otherwise',
      () {
        expect(StoryDetailMode.parse('read'), StoryDetailMode.read);
        expect(StoryDetailMode.parse('LISTEN'), StoryDetailMode.listen);
        expect(StoryDetailMode.parse('readalong'), StoryDetailMode.readAlong);
        expect(StoryDetailMode.parse('quickread'), StoryDetailMode.quickRead);
        expect(StoryDetailMode.parse('watch'), StoryDetailMode.watch);
        expect(StoryDetailMode.parse('unknown'), isNull);
        expect(StoryDetailMode.parse(''), isNull);
        expect(StoryDetailMode.parse(null), isNull);
      },
    );
  });

  group('availableModes, resolveStoryMode, alsoAvailable', () {
    test('returns available modes in priority order', () {
      final full = _makeStory(
        chapters: const [StoryChapter(title: 'Ch 1', slug: 'ch-1', order: 1)],
        audios: const [
          StoryMedia(title: 'T 1', slug: 't-1', readAlongAvailable: true),
        ],
        summary: 'Short summary',
        videos: const [StoryMedia(id: 7, title: 'Vid', slug: 'vid')],
      );
      expect(availableModes(full), [
        StoryDetailMode.read,
        StoryDetailMode.listen,
        StoryDetailMode.readAlong,
        StoryDetailMode.quickRead,
        StoryDetailMode.watch,
      ]);
      expect(alsoAvailable(full, StoryDetailMode.listen), [
        StoryDetailMode.read,
        StoryDetailMode.readAlong,
        StoryDetailMode.quickRead,
        StoryDetailMode.watch,
      ]);
    });

    test(
      'resolveStoryMode honors requested mode if available and falls back otherwise',
      () {
        final story = _makeStory(
          chapters: const [StoryChapter(title: 'Ch 1', slug: 'ch-1', order: 1)],
          audios: const [StoryMedia(title: 'T 1', slug: 't-1')],
          summary: 'Summary text',
        );
        expect(
          resolveStoryMode(story, StoryDetailMode.listen),
          StoryDetailMode.listen,
        );
        expect(
          resolveStoryMode(story, StoryDetailMode.quickRead),
          StoryDetailMode.quickRead,
        );
        // Requested mode missing -> falls back to first available (read).
        expect(
          resolveStoryMode(story, StoryDetailMode.watch),
          StoryDetailMode.read,
        );
        expect(resolveStoryMode(story, null), StoryDetailMode.read);
      },
    );

    test('resolveStoryMode falls back to listen for an audio-only story', () {
      final audioOnly = _makeStory(
        audios: const [StoryMedia(title: 'T 1', slug: 't-1')],
      );
      expect(availableModes(audioOnly), [StoryDetailMode.listen]);
      expect(
        resolveStoryMode(audioOnly, StoryDetailMode.read),
        StoryDetailMode.listen,
      );
      expect(resolveStoryMode(audioOnly, null), StoryDetailMode.listen);
      expect(alsoAvailable(audioOnly, StoryDetailMode.listen), isEmpty);
    });

    test('watch requires a video with a non-null id', () {
      final noIdVideo = _makeStory(
        videos: const [StoryMedia(title: 'Legacy', slug: 'legacy')],
      );
      expect(availableModes(noIdVideo), isEmpty);
    });
  });

  group('duration formatters', () {
    test('formatListeningTime formats hours+minutes, minutes, and seconds', () {
      expect(formatListeningTime(null), isNull);
      expect(formatListeningTime(0), isNull);
      expect(formatListeningTime(-10), isNull);
      expect(formatListeningTime(32), '32 s');
      expect(formatListeningTime(45 * 60), '45 m');
      expect(formatListeningTime(11 * 3600 + 20 * 60), '11 h 20 m');
      expect(formatListeningTime(2 * 3600), '2 h');
    });

    test('formatTrackDuration formats mm:ss and h:mm:ss', () {
      expect(formatTrackDuration(null), isNull);
      expect(formatTrackDuration(0), isNull);
      expect(formatTrackDuration(-5), isNull);
      expect(formatTrackDuration(33 * 60 + 40), '33:40');
      expect(formatTrackDuration(3600 + 5 * 60 + 12), '1:05:12');
    });
  });
}
