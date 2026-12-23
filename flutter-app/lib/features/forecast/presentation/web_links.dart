import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../../../shared/app_colors.dart';

class ForecastFooter extends StatelessWidget {
  const ForecastFooter({super.key});

  static final _source = Uri.parse('https://github.com/barrar/powder-meter-v2');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 4,
        children: [
          Text(
            'Powder Meter',
            style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            '© 2026 Jeremiah Barrar',
            style: theme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          _ExternalLink(
            url: _source,
            label: 'Source code on GitHub',
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.code, size: 18, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Source code on GitHub',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExternalLink extends StatelessWidget {
  const _ExternalLink({
    required this.url,
    required this.label,
    required this.child,
  });

  final Uri url;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      linkUrl: url,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () =>
            web.window.open(url.toString(), '_blank', 'noopener,noreferrer'),
        child: ExcludeSemantics(child: child),
      ),
    );
  }
}

class StoreBadges extends StatelessWidget {
  const StoreBadges({super.key});

  static final _googlePlay = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.nobrakes.android.powdermeter',
  );

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _AppStoreBadge(),
          // The Google Play artwork includes its own transparent padding.
          _ExternalLink(
            url: _googlePlay,
            label: 'Get it on Google Play',
            child: Image.asset(
              'assets/icons/google-play.png',
              width: 155,
              height: 60,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppStoreBadge extends StatelessWidget {
  const _AppStoreBadge();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Coming soon to App Store',
      enabled: false,
      excludeSemantics: true,
      child: Container(
        width: 135,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: const Color(0xffa6a6a6)),
          borderRadius: BorderRadius.circular(5),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.apple, color: Colors.white, size: 30),
            SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coming soon to',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        height: 1,
                      ),
                    ),
                    Text(
                      'App Store',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.05,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
