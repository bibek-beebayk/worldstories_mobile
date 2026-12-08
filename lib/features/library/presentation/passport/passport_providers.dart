import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gamification_repository.dart';
import 'passport_logic.dart';

final passportProvider = FutureProvider<PassportSummary>(
  (ref) => ref.read(gamificationRepositoryProvider).fetchPassport(),
);

final passportCountryProvider =
    FutureProvider.family<PassportCountryDetail, String>(
      (ref, code) =>
          ref.read(gamificationRepositoryProvider).fetchPassportCountry(code),
    );

class PassportFilterNotifier extends Notifier<PassportFilter> {
  @override
  PassportFilter build() => PassportFilter.all;

  void select(PassportFilter filter) => state = filter;
}

final passportFilterProvider =
    NotifierProvider<PassportFilterNotifier, PassportFilter>(
      PassportFilterNotifier.new,
    );

class PassportSortNotifier extends Notifier<PassportSort> {
  @override
  PassportSort build() => PassportSort.mostCompleted;

  void select(PassportSort sort) => state = sort;
}

final passportSortProvider =
    NotifierProvider<PassportSortNotifier, PassportSort>(
      PassportSortNotifier.new,
    );
