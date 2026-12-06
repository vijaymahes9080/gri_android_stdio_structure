import 'package:flutter/material.dart';

import '../services/verified_institution_content.dart';

/// Renders the official GRI campus map.
///
/// The published source image is 11076x4917 (4.9 MB, ~54 megapixels). Decoding
/// that on a phone is slow enough to leave the map card on a spinner for many
/// seconds and can exhaust memory. The app therefore ships a 2400px offline
/// copy and only falls back to the remote original if the asset is missing.
class GriCampusMap extends StatelessWidget {
  final BoxFit fit;
  final String? semanticsLabel;

  const GriCampusMap({
    super.key,
    this.fit = BoxFit.contain,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    // The official map artwork has a white background; painting a white slate
    // behind a `BoxFit.contain` render keeps letterboxing invisible in both
    // light and dark themes.
    return ColoredBox(
      color: Colors.white,
      child: Image.asset(
        VerifiedInstitution.campusMapAsset,
        fit: fit,
        filterQuality: FilterQuality.medium,
        semanticLabel: semanticsLabel ?? 'Official GRI campus map',
        errorBuilder: (context, error, stackTrace) => Image.network(
          VerifiedInstitution.campusMapImageUrl,
          fit: fit,
          semanticLabel: semanticsLabel ?? 'Official GRI campus map',
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.06),
              child: const Center(child: CircularProgressIndicator()),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            color: Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: 0.08),
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Official map image could not be loaded. '
                  'Use the map button below to open it in the browser.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
