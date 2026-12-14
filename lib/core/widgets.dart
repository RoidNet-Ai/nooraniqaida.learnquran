import 'package:material_ui/material_ui.dart';

import '../data/quiz.dart';
import 'l10n/strings.dart';
import 'theme/app_theme.dart';

/// Draws a prompt or a choice in the right font.
class KindText extends StatelessWidget {
  const KindText(
    this.text,
    this.kind, {
    super.key,
    this.size = 28,
    this.color,
    this.arabicScale = 1.0,
  });

  final String text;
  final Kind kind;
  final double size;
  final Color? color;
  final double arabicScale;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case Kind.arabic:
        return Text(
          text,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: AppText.arabic(size * 1.3 * arabicScale, color: color),
        );
      case Kind.latin:
        return Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.latin(size * 0.75, color: color),
        );
      case Kind.key:
        return Text(
          context.t(text),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: size * 0.6, color: color),
        );
      case Kind.text:
        return Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: size * 0.7, color: color),
        );
    }
  }
}

/// A titled card that groups related content.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Emerald gradient hero card.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.seed, AppColors.deep],
        ),
      ),
      child: child,
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.text, required this.good});
  final String text;
  final bool good;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: good ? AppColors.goldSoft : AppColors.chipNeutral,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.deep,
        ),
      ),
    );
  }
}

/// A small tile with Arabic on top and an optional Latin reading below.
class ReadTile extends StatelessWidget {
  const ReadTile({
    super.key,
    required this.arabic,
    this.lat = '',
    this.label = '',
    this.size = 30,
    this.onTap,
    this.playing = false,
  });

  final String arabic;
  final String lat;
  final String label;
  final double size;
  final VoidCallback? onTap;

  /// True while this tile's audio is playing: highlighted with a speaker.
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: [arabic, if (lat.isNotEmpty) lat].join(' '),
      child: Card(
        color: playing ? scheme.primaryContainer : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  arabic,
                  textDirection: TextDirection.rtl,
                  style: AppText.arabic(
                    size,
                    color: scheme.onSurface,
                    height: 1.9,
                  ),
                ),
                if (lat.isNotEmpty)
                  Text(
                    lat,
                    style: AppText.latin(13, color: scheme.primary),
                    textAlign: TextAlign.center,
                  ),
                if (label.isNotEmpty)
                  Text(
                    label,
                    style: AppText.latin(11, color: scheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                if (onTap != null)
                  Icon(
                    playing ? Icons.volume_up : Icons.volume_up_outlined,
                    size: 16,
                    color: playing
                        ? scheme.primary
                        : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Arabic words in list rows always sit on the physical right edge, next to
/// the start of the Arabic reading direction. In a left-to-right UI that is
/// the trailing slot; in a right-to-left UI (Arabic, Urdu) it is the leading
/// slot, otherwise the word is pushed to the far left of the screen.
bool isRtlUi(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl;

Widget? arabicLeading(BuildContext context, String text, double size) =>
    isRtlUi(context) ? _arabicSlot(text, size) : null;

Widget? arabicTrailing(BuildContext context, String text, double size) =>
    isRtlUi(context) ? null : _arabicSlot(text, size);

Widget _arabicSlot(String text, double size) =>
    Text(text, textDirection: TextDirection.rtl, style: AppText.arabic(size));
