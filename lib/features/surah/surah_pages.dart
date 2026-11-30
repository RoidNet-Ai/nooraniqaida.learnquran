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
import '../quiz/quiz_page.dart';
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
                    final read = app.ayahsRead[s.number]?.length ?? 0;
                    return ListTile(
                      leading: CircleAvatar(child: Text('${s.number}')),
                      title: Text(s.nameLatin),
                      subtitle: Text(
                        '${context.t(s.meccan ? 'meccan' : 'medinan')} · '
                        '${context.t('ayahCount', {'n': '${s.ayahCount}'})}'
                        '${read > 0 ? ' · $read/${s.ayahCount}' : ''}',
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
  const SurahReaderPage({super.key, required this.number});
  final int number;

  @override
  ConsumerState<SurahReaderPage> createState() => _SurahReaderPageState();
}

class _SurahReaderPageState extends ConsumerState<SurahReaderPage> {
  @override
  void dispose() {
    AudioService.instance.stop();
    super.dispose();
  }

  Future<void> _play(int ayah) async {
    final app = ref.read(appProvider);
    final ok = await AudioService.instance.playAyah(
      app.reciter,
      widget.number,
      ayah,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('audioFail'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepo.instance;
    final meta = surahMeta[widget.number - 1];
    final app = ref.watch(appProvider);
    final read = app.ayahsRead[widget.number] ?? const <int>{};
    final showBismillah = widget.number != 1 && widget.number != 9;
    return Scaffold(
      appBar: AppBar(
        // LRI..PDI keeps "2. Al-Baqara" in reading order inside RTL screens.
        title: Text('\u2066${meta.number}. ${meta.nameLatin}\u2069'),
        actions: [
          IconButton(
            tooltip: context.t('surahQuiz'),
            icon: const Icon(Icons.quiz_outlined),
            onPressed: () => context.push(
              '/quiz',
              extra: QuizArgs('', surahWordQuestions(widget.number, Random())),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
            meta.nameAr,
            textAlign: TextAlign.center,
            style: AppText.arabic(34 * app.arabicScale, height: 2.3),
          ),
          Text(
            context.t('readProgress', {
              'a': '${read.length}',
              'n': '${meta.ayahCount}',
            }),
            textAlign: TextAlign.center,
          ),
          if (showBismillah)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                repo.bismillahDisplay,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: (repo.usesComplexText ? AppText.quran : AppText.arabic)(
                  28 * app.arabicScale,
                ),
              ),
            ),
          for (var n = 1; n <= meta.ayahCount; n++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      repo.ayahDisplay(widget.number, n),
                      textDirection: TextDirection.rtl,
                      style: (repo.usesComplexText
                          ? AppText.quran
                          : AppText.arabic)(30 * app.arabicScale),
                    ),
                    Row(
                      children: [
                        Text(context.t('ayahNo', {'n': '$n'})),
                        const Spacer(),
                        IconButton(
                          tooltip: context.t('playAyah'),
                          icon: const Icon(Icons.play_circle_outline),
                          onPressed: () => _play(n),
                        ),
                        IconButton(
                          tooltip: context.t('markRead'),
                          icon: Icon(
                            read.contains(n)
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: read.contains(n) ? AppColors.success : null,
                          ),
                          onPressed: () => ref
                              .read(appProvider.notifier)
                              .markAyah(widget.number, n, !read.contains(n)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              '${context.t(repo.usesComplexText ? 'textSourceKf' : 'textSource')}\n${context.t('readerWarn')}\n${repo.usesComplexText ? AppConfig.kfgqpcUrl : AppConfig.tanzilUrl}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
