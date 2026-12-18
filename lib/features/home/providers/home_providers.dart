import 'package:flutter_riverpod/flutter_riverpod.dart';

/// آخر موضع في المصحف. القيمة الفاضية معناها إنه لسه ما بدأش.
class LastRead {
  const LastRead({
    required this.surahName,
    required this.page,
    this.totalPages = 604,
  });

  final String surahName;
  final int page;
  final int totalPages;

  double get fraction => (page / totalPages).clamp(0, 1).toDouble();
}

final lastReadProvider = Provider<LastRead?>((ref) => null);
