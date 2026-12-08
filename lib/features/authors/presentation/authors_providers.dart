import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/authors_repository.dart';

final authorsRepositoryProvider = Provider<AuthorsRepository>(
  (ref) => AuthorsRepository(ref.watch(apiClientProvider)),
);

final authorsOverviewProvider = FutureProvider<AuthorsOverview>(
  (ref) => ref.read(authorsRepositoryProvider).fetchOverview(),
);

final authorsDirectoryProvider =
    FutureProvider.family<AuthorsPage, AuthorsQuery>(
      (ref, query) => ref
          .read(authorsRepositoryProvider)
          .fetchAuthors(
            q: query.q,
            letter: query.letter,
            country: query.country,
            era: query.era,
            genre: query.genre,
            sort: query.sort,
            page: query.page,
          ),
    );

final authorDetailProvider = FutureProvider.family<AuthorDetail, String>(
  (ref, slugOrId) => ref.read(authorsRepositoryProvider).fetchAuthor(slugOrId),
);

final traditionalTalesProvider =
    FutureProvider.family<TraditionalTalesPage, int>(
      (ref, page) =>
          ref.read(authorsRepositoryProvider).fetchTraditionalTales(page: page),
    );
