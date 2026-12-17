import 'package:flutter_riverpod/flutter_riverpod.dart';

/// تقدّم أذكار الصباح والمساء. الأرقام دي مؤقتة لحد ما شاشة الأذكار تجيب
/// عدّاداتها الحقيقية من قاعدة البيانات في خطوتها.
class DhikrProgress {
  const DhikrProgress({required this.done, required this.total});

  final int done;
  final int total;

  double get fraction => total == 0 ? 0 : (done / total).clamp(0, 1).toDouble();
}

class DhikrProgressNotifier extends Notifier<DhikrProgress> {
  DhikrProgressNotifier({this.total = 12});

  final int total;

  @override
  DhikrProgress build() => DhikrProgress(done: 0, total: total);
}

final morningAdhkarProgressProvider =
    NotifierProvider<DhikrProgressNotifier, DhikrProgress>(
      () => DhikrProgressNotifier(),
    );

final eveningAdhkarProgressProvider =
    NotifierProvider<DhikrProgressNotifier, DhikrProgress>(
      () => DhikrProgressNotifier(),
    );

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
