import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/data/home_repository.dart';
import '../data/library_repository.dart';
import 'widgets/library_models.dart';

final libraryPageProvider = FutureProvider.family<LibraryPage, String>(
  (ref, endpoint) => ref.read(libraryRepositoryProvider).fetch(endpoint),
);

final recommendationsProvider = FutureProvider<List<StorySummary>>(
  (ref) => ref.read(libraryRepositoryProvider).fetchRecommendations(),
);

class LibrarySectionNotifier extends Notifier<LibrarySection> {
  @override
  LibrarySection build() => LibrarySection.inProgress;

  void select(LibrarySection section) => state = section;
}

final librarySectionProvider =
    NotifierProvider<LibrarySectionNotifier, LibrarySection>(
      LibrarySectionNotifier.new,
    );
