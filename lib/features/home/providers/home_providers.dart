import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/providers/quran_providers.dart';

/// آخر موضع في المصحف — بييجي من قارئ المصحف نفسه، فالكارت في الرئيسية
/// بيتحدث لما المستخدم يقرأ.
final lastReadProvider = Provider<QuranLastRead?>(
  (ref) => ref.watch(quranLastReadProvider),
);
