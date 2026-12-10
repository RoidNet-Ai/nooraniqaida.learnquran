import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/quran_repo.dart';
import '../../data/riwayat.dart';
import '../../data/surah_meta.dart';

/// Bookmarked ayahs in reading order. Tapping one opens the reader there.
class BookmarksPage extends ConsumerWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final marks = ref.read(appProvider.notifier).bookmarksInOrder;
    final repo = QuranRepo.instance;
    final info = riwayahInfo(app.riwayah);
    final hafs = app.riwayah == 'hafs';
    return Scaffold(
      appBar: AppBar(title: Text(context.t('bookmarks'))),
      body: marks.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.t('noBookmarks'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: marks.length,
              itemBuilder: (_, i) {
                final surah = marks[i][0];
                final ayah = marks[i][1];
                final meta = surahMeta[surah - 1];
                final list = hafs
                    ? const <String>[]
                    : repo.surahAyahs(info.key, surah);
                final text = hafs
                    ? repo.ayahDisplay(surah, ayah)
                    : (ayah <= list.length ? list[ayah - 1] : '');
                return Card(
                  child: InkWell(
                    onTap: () => context.push('/surah/$surah?ayah=$ayah'),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            text,
                            textDirection: TextDirection.rtl,
                            style: hafs
                                ? (repo.usesComplexText
                                      ? AppText.quran
                                      : AppText.arabic)(26 * app.arabicScale)
                                : AppText.quranRiwayah(
                                    info.fontFamily,
                                    26 * app.arabicScale,
                                  ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  // LRI..PDI keeps the number in reading order
                                  // inside an Arabic screen.
                                  '\u2066${meta.number}. ${meta.nameLatin}\u2069 '
                                  '\u00b7 ${context.t('ayahNo', {'n': '$ayah'})}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                tooltip: context.t('removeBookmark'),
                                icon: const Icon(Icons.bookmark),
                                onPressed: () => ref
                                    .read(appProvider.notifier)
                                    .toggleBookmark(surah, ayah),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
