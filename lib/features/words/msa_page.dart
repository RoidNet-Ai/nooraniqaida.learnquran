import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/widgets.dart';
import '../../data/msa_data.dart';

/// Arabic starter: everyday Modern Standard Arabic words, fully vowelled.
class MsaPage extends StatelessWidget {
  const MsaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('msaTitle'))),
      body: ValueListenableBuilder(
        valueListenable: PurchaseService.state,
        builder: (context, _, _) {
          final pro = PurchaseService.proUnlocked;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                context.t('msaNote'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < msaTopics.length; i++)
                Card(
                  child: ListTile(
                    title: Text(context.t(msaTopics[i].titleKey)),
                    subtitle: Text(
                      IAPConfig.msaTopicOpen(i, pro: pro)
                          ? '${msaTopics[i].words.length}'
                          : context.t('lockedPro'),
                    ),
                    trailing: Icon(
                      IAPConfig.msaTopicOpen(i, pro: pro)
                          ? Icons.chevron_right
                          : Icons.lock_outline,
                    ),
                    onTap: () => context.push(
                      IAPConfig.msaTopicOpen(i, pro: pro)
                          ? '/words/msa/$i'
                          : '/paywall',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class MsaTopicPage extends StatelessWidget {
  const MsaTopicPage({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final topic = msaTopics[index];
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.t(topic.titleKey))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final w in topic.words)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: Text(w.meaning(lang)),
                leading: arabicLeading(context, w.ar, 32),
                trailing: arabicTrailing(context, w.ar, 32),
              ),
            ),
        ],
      ),
    );
  }
}
