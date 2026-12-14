import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum.dart';
import '../../data/quran_repo.dart';
import '../../data/riwayat.dart';
import '../quiz/quiz_page.dart';
import 'mushaf_pages.dart';
import '../../data/surah_meta.dart';

class SurahListPage extends ConsumerStatefulWidget {
  const SurahListPage({super.key});

  @override
  ConsumerState<SurahListPage> createState() => _SurahListPageState();
}

class _SurahListPageState extends ConsumerState<SurahListPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final q = _q.trim().toLowerCase();
    final list = [
      for (final s in surahMeta)
        if (q.isEmpty ||
            s.nameLatin.toLowerCase().contains(q) ||
            s.nameAr.contains(q) ||
            '${s.number}' == q)
          s,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('readTitle'))),
      body: ValueListenableBuilder(
        valueListenable: PurchaseService.state,
        builder: (context, _, _) {
          return Column(
            children: [
              if (app.lastSurah > 0)
                _ContinueCard(surah: app.lastSurah, ayah: app.lastAyah),
              ListTile(
                leading: const Icon(Icons.bookmark_border),
                // The count rides with the label: a trailing chevron mirrors
                // in Arabic, and a bare trailing number floats away from it.
                title: Text(
                  app.bookmarks.isEmpty
                      ? context.t('bookmarks')
                      : '${context.t('bookmarks')} \u00b7 ${app.bookmarks.length}',
                ),
                onTap: () => context.push('/bookmarks'),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: context.t('surahSearch'),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final s = list[i];
                    final hafs = app.riwayah == 'hafs';
                    final total = hafs
                        ? s.ayahCount
                        : QuranRepo.instance.ayahCountFor(
                            app.riwayah,
                            s.number,
                          );
                    final read = hafs
                        ? (app.ayahsRead[s.number]?.length ?? 0)
                        : 0;
                    return ListTile(
                      leading: CircleAvatar(child: Text('${s.number}')),
                      title: Text(s.nameLatin),
                      subtitle: Text(
                        '${context.t(s.meccan ? 'meccan' : 'medinan')} · '
                        '${context.t('ayahCount', {'n': '$total'})}'
                        '${read > 0 ? ' · $read/$total' : ''}',
                      ),
                      trailing: Text(s.nameAr, style: AppText.arabic(24)),
                      onTap: () => context.push('/surah/${s.number}'),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SurahReaderPage extends ConsumerStatefulWidget {
  const SurahReaderPage({super.key, required this.number, this.initialAyah});

  final int number;

  /// Ayah to bring into view when the page opens, from Continue or a bookmark.
  final int? initialAyah;

  @override
  ConsumerState<SurahReaderPage> createState() => _SurahReaderPageState();
}

class _SurahReaderPageState extends ConsumerState<SurahReaderPage> {
  /// One key per ayah card, so a bookmark or Continue can scroll to it.
  final Map<int, GlobalKey> _ayahKeys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = ref.read(appProvider);
      if (app.lastSurah != widget.number) {
        ref
            .read(appProvider.notifier)
            .markLastRead(widget.number, widget.initialAyah ?? 1);
      }
      final target = widget.initialAyah;
      final ctx = target == null ? null : _ayahKeys[target]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.1,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  @override
  void dispose() {
    AudioService.instance.stop();
    super.dispose();
  }

  Future<void> _playFrom(int ayah) async {
    final app = ref.read(appProvider);
    final service = AudioService.instance;
    if (service.playingGlobalAyah.value ==
        QuranRepo.globalAyah(widget.number, ayah)) {
      await service.stop();
      return;
    }
    ref.read(appProvider.notifier).markLastRead(widget.number, ayah);
    final outcome = await service.playSequence(
      reciter: app.reciter,
      surah: widget.number,
      from: ayah,
      to: surahMeta[widget.number - 1].ayahCount,
      speed: app.playbackSpeed,
      repeat: app.repeatAyah,
    );
    if (outcome == AudioOutcome.failed && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('audioFail'))));
    }
  }

  Future<void> _playSurah(RiwayahInfo info) async {
    final outcome = await AudioService.instance.playSurahUrl(
      info.surahUrl(widget.number),
      speed: ref.read(appProvider).playbackSpeed,
    );
    if (outcome == AudioOutcome.failed && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('audioFail'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepo.instance;
    final meta = surahMeta[widget.number - 1];
    final app = ref.watch(appProvider);
    final info = riwayahInfo(app.riwayah);
    // Hafs is the learning text and keeps per-ayah play and reading progress.
    // The other riwayat show their own text and stream the whole surah, because
    // their audio is published one file per surah.
    final other = info.key == 'hafs'
        ? const <String>[]
        : repo.surahAyahs(info.key, widget.number);
    final read = app.ayahsRead[widget.number] ?? const <int>{};
    final showBismillah = widget.number != 1 && widget.number != 9;
    final count = other.isEmpty ? meta.ayahCount : other.length;
    final basmalah = other.isEmpty
        ? repo.bismillahDisplay
        : repo.surahAyahs(info.key, 1).first;
    // The page layout ships only with the approved Hafs file.
    final pagesView =
        info.key == 'hafs' && repo.pageCount > 0 && app.readerView == 'pages';
    return Scaffold(
      appBar: AppBar(
        // LRI..PDI keeps "2. Al-Baqara" in reading order inside RTL screens.
        title: Text('\u2066${meta.number}. ${meta.nameLatin}\u2069'),
        actions: [
          if (info.key == 'hafs' && repo.pageCount > 0)
            IconButton(
              tooltip: context.t(
                app.readerView == 'pages' ? 'ayahView' : 'pageView',
              ),
              icon: Icon(
                app.readerView == 'pages'
                    ? Icons.view_list_outlined
                    : Icons.menu_book_outlined,
              ),
              onPressed: () => ref
                  .read(appProvider.notifier)
                  .setReaderView(app.readerView == 'pages' ? 'ayahs' : 'pages'),
            ),
          // A stop button appears only while something is playing, so it never
          // sits there doing nothing.
          ValueListenableBuilder<int?>(
            valueListenable: AudioService.instance.playingGlobalAyah,
            builder: (context, playing, _) => playing == null
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: context.t('stopAudio'),
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: () => AudioService.instance.stop(),
                  ),
          ),
          if (other.isEmpty)
            IconButton(
              tooltip: context.t('surahQuiz'),
              icon: const Icon(Icons.quiz_outlined),
              onPressed: () => context.push(
                '/quiz',
                extra: QuizArgs(
                  '',
                  surahWordQuestions(widget.number, Random()),
                ),
              ),
            )
          else if (info.hasStream)
            IconButton(
              tooltip: context.t('playSurah'),
              icon: const Icon(Icons.play_circle_outline),
              onPressed: () => _playSurah(info),
            ),
        ],
      ),
      body: pagesView
          ? MushafView(
              // Keyed by surah: without it the page view keeps its state when
              // the route moves from one surah to the next, and the reader
              // would show the previous surah's page.
              key: ValueKey('mushaf-${widget.number}'),
              initialPage:
                  repo.pageForAyah(widget.number, widget.initialAyah ?? 1) ?? 1,
            )
          : ValueListenableBuilder<int?>(
              valueListenable: AudioService.instance.playingGlobalAyah,
              builder: (context, playing, _) => ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(
                    meta.nameAr,
                    textAlign: TextAlign.center,
                    style: AppText.arabic(34 * app.arabicScale, height: 2.3),
                  ),
                  if (other.isEmpty)
                    Text(
                      context.t('readProgress', {
                        'a': '${read.length}',
                        'n': '${meta.ayahCount}',
                      }),
                      textAlign: TextAlign.center,
                    )
                  else
                    Text(
                      '\u2066${info.nameEn}\u2069 \u00b7 \u2067${info.nameAr}\u2069 \u00b7 $count',
                      textAlign: TextAlign.center,
                    ),
                  _ReaderControls(
                    speed: app.playbackSpeed,
                    repeat: other.isEmpty ? app.repeatAyah : null,
                    onSpeed: (v) {
                      ref.read(appProvider.notifier).setPlaybackSpeed(v);
                      AudioService.instance.setSpeed(v);
                    },
                    onRepeat: (v) =>
                        ref.read(appProvider.notifier).setRepeatAyah(v),
                  ),
                  // The other riwayat's files carry no surah-opening bismillah: in
                  // their counting it is not part of ayah 1, so none is printed here.
                  if (showBismillah && other.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        basmalah,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: (repo.usesComplexText
                            ? AppText.quran
                            : AppText.arabic)(28 * app.arabicScale),
                      ),
                    ),
                  for (var n = 1; n <= count; n++)
                    Card(
                      key: _ayahKeys.putIfAbsent(n, GlobalKey.new),
                      // The ayah being recited is tinted so the eye can follow it.
                      color: playing == QuranRepo.globalAyah(widget.number, n)
                          ? AppColors.goldSoft.withValues(alpha: 0.55)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              other.isEmpty
                                  ? repo.ayahDisplay(widget.number, n)
                                  : other[n - 1],
                              textDirection: TextDirection.rtl,
                              style: other.isEmpty
                                  ? (repo.usesComplexText
                                        ? AppText.quran
                                        : AppText.arabic)(30 * app.arabicScale)
                                  : AppText.quranRiwayah(
                                      info.fontFamily,
                                      30 * app.arabicScale,
                                    ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    context.t('ayahNo', {'n': '$n'}),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (other.isEmpty) ...[
                                  IconButton(
                                    tooltip: context.t(
                                      playing ==
                                              QuranRepo.globalAyah(
                                                widget.number,
                                                n,
                                              )
                                          ? 'stopAudio'
                                          : 'playAyah',
                                    ),
                                    icon: Icon(
                                      playing ==
                                              QuranRepo.globalAyah(
                                                widget.number,
                                                n,
                                              )
                                          ? Icons.stop_circle_outlined
                                          : Icons.play_circle_outline,
                                    ),
                                    onPressed: () => _playFrom(n),
                                  ),
                                  IconButton(
                                    tooltip: context.t('markRead'),
                                    icon: Icon(
                                      read.contains(n)
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      color: read.contains(n)
                                          ? AppColors.success
                                          : null,
                                    ),
                                    onPressed: () {
                                      final notifier = ref.read(
                                        appProvider.notifier,
                                      );
                                      final wasRead = read.contains(n);
                                      notifier.markAyah(
                                        widget.number,
                                        n,
                                        !wasRead,
                                      );
                                      if (!wasRead) {
                                        notifier.markLastRead(widget.number, n);
                                      }
                                    },
                                  ),
                                  IconButton(
                                    tooltip: context.t(
                                      app.isBookmarked(widget.number, n)
                                          ? 'removeBookmark'
                                          : 'bookmark',
                                    ),
                                    icon: Icon(
                                      app.isBookmarked(widget.number, n)
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                      color: app.isBookmarked(widget.number, n)
                                          ? AppColors.gold
                                          : null,
                                    ),
                                    onPressed: () => ref
                                        .read(appProvider.notifier)
                                        .toggleBookmark(widget.number, n),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      other.isEmpty
                          ? '${context.t(repo.usesComplexText ? 'textSourceKf' : 'textSource')}\n${context.t('readerWarn')}\n${repo.usesComplexText ? AppConfig.kfgqpcUrl : AppConfig.tanzilUrl}'
                          : '${context.t('riwayahSource', {'r': info.nameEn, 'c': info.reciter})}\n${context.t('readerWarn')}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Speed and per-ayah repeat controls for the reader. Chips rather than a
/// slider: one tap to choose, and the current value is always visible.
class _ReaderControls extends StatelessWidget {
  const _ReaderControls({
    required this.speed,
    required this.repeat,
    required this.onSpeed,
    required this.onRepeat,
  });

  final double speed;

  /// Null hides the repeat chips, for the surah-level audio of the other
  /// riwayat where there is no ayah to repeat.
  final int? repeat;
  final ValueChanged<double> onSpeed;
  final ValueChanged<int> onRepeat;

  /// LRI..PDI keeps "1.5x" in that order inside an Arabic (RTL) row, where the
  /// multiplication sign would otherwise jump to the left of the number.
  static String _times(double v) =>
      '\u2066${v == v.roundToDouble() ? v.toInt() : v}\u00d7\u2069';

  /// A compact chip, so the whole speed row fits one line on a phone.
  static Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 2),
              child: Text(context.t('speed')),
            ),
            for (final v in AppStore.speeds)
              _chip(
                label: _times(v),
                selected: v == speed,
                onTap: () => onSpeed(v),
              ),
          ],
        ),
        if (repeat != null)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 2),
                child: Text(context.t('repeat')),
              ),
              for (final v in AppStore.repeats)
                _chip(
                  label: v == 1
                      ? context.t('repeatOnce')
                      : _times(v.toDouble()),
                  selected: v == repeat,
                  onTap: () => onRepeat(v),
                ),
            ],
          ),
      ],
    );
  }
}

/// Offers the way back to where the reader stopped.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  @override
  Widget build(BuildContext context) {
    final meta = surahMeta[surah - 1];
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      color: AppColors.goldSoft.withValues(alpha: 0.5),
      child: ListTile(
        leading: const Icon(Icons.play_arrow),
        title: Text(context.t('continueReading')),
        subtitle: Text(
          // LRI..PDI keeps the number and name in reading order in Arabic.
          '\u2066${meta.number}. ${meta.nameLatin}\u2069 \u00b7 '
          '${context.t('ayahNo', {'n': '$ayah'})}',
        ),
        onTap: () => context.push('/surah/$surah?ayah=$ayah'),
      ),
    );
  }
}
