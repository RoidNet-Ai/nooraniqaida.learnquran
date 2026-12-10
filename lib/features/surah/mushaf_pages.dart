import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/quran_repo.dart';
import '../../data/surah_meta.dart';

/// The mushaf pages of the approved file, one page per screen.
///
/// The page breaks are the release's own. The line breaks inside a page are
/// not in the release: they are reconstructed and validated against the King
/// Fahd print for all 6,236 ayahs, so nothing here may be described as a
/// printed or exact print layout.
class MushafView extends ConsumerStatefulWidget {
  const MushafView({super.key, required this.initialPage});

  final int initialPage;

  @override
  ConsumerState<MushafView> createState() => _MushafViewState();
}

class _MushafViewState extends ConsumerState<MushafView> {
  late final PageController _controller;
  late int _pageNumber;

  @override
  void initState() {
    super.initState();
    _pageNumber = widget.initialPage;
    _controller = PageController(initialPage: _pageNumber - 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final repo = QuranRepo.instance;
    final pages = repo.mushafPages;
    if (pages == null || pages.isEmpty) {
      return Center(child: Text(context.t('pageViewUnavailable')));
    }
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: pages.length,
            onPageChanged: (i) => setState(() => _pageNumber = i + 1),
            itemBuilder: (_, i) => _page(pages[i], app),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            // LRI..PDI keeps "2 / 604" in that order in an Arabic screen.
            '\u2066$_pageNumber / ${pages.length}\u2069',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _page(MushafPage page, AppState app) {
    final repo = QuranRepo.instance;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in page.items)
                if (item.isSurahHeader)
                  _surahHeader(item.surah!, app, repo)
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      item.text,
                      textDirection: TextDirection.rtl,
                      // Ragged, as a book page: each line ends where its words
                      // end. Justifying would stretch the gaps between words,
                      // and wide gaps in Quran text read as a mistake. Never
                      // stretch with kashida to fake a flush line either.
                      textAlign: TextAlign.start,
                      style: AppText.quran(21 * app.arabicScale),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _surahHeader(int surah, AppState app, QuranRepo repo) {
    final meta = surahMeta[surah - 1];
    // Surah 1's bismillah is its first ayah and surah 9 has none, so the
    // header carries the name only for those two.
    final withBismillah = surah != 1 && surah != 9;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.goldSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(
            meta.nameAr,
            textDirection: TextDirection.rtl,
            style: AppText.arabic(19 * app.arabicScale),
          ),
          if (withBismillah)
            Text(
              repo.bismillahDisplay,
              textDirection: TextDirection.rtl,
              style: AppText.quran(19 * app.arabicScale),
            ),
        ],
      ),
    );
  }
}
