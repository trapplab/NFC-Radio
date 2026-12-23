import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import 'figures.dart';

class FiguresGallery extends StatefulWidget {
  static const double _imageSize = 110;

  const FiguresGallery({super.key});

  @override
  State<FiguresGallery> createState() => _FiguresGalleryState();
}

class _FiguresGalleryState extends State<FiguresGallery> {
  List<Figure>? _figures = Figures.cached;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final figures = await Figures.fetch();
      if (!mounted) return;
      setState(() {
        _figures = figures;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Error fetching figures: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _launchUrl(String link) async {
    final Uri url = Uri.parse(link);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final figures = _figures ?? const <Figure>[];
    final showPlaceholder = _figures == null && _loading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_failed && _figures == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(l10n.couldNotLoadFigures)),
                TextButton(onPressed: _load, child: Text(l10n.retry)),
              ],
            ),
          ),
        SizedBox(
          height: FiguresGallery._imageSize + 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: (showPlaceholder ? 1 : figures.length) + 1,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              if (showPlaceholder && index == 0) {
                return _GalleryItem(
                  label: '',
                  child: Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(),
                  ),
                );
              }
              final figureIndex = showPlaceholder ? index - 1 : index;
              if (figureIndex >= figures.length) {
                return _GalleryItem(
                  label: l10n.figuresShowAll,
                  onTap: () => _launchUrl(Figures.shopUrl),
                  child: _IconTile(icon: Icons.storefront_outlined),
                );
              }
              final figure = figures[figureIndex];
              final imageUrl = figure.imageUrl;
              return _GalleryItem(
                label: figure.name,
                badge: figure.isFree ? l10n.figureFree : null,
                onTap: () => _launchUrl(figure.url),
                child: imageUrl == null
                    ? _IconTile(icon: Icons.toys_outlined)
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 330,
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                            ? child
                            : _IconTile(icon: Icons.toys_outlined),
                        errorBuilder: (context, error, stackTrace) =>
                            _IconTile(icon: Icons.toys_outlined),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;

  const _IconTile({required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(icon, size: 40, color: theme.colorScheme.primary),
    );
  }
}

class _GalleryItem extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final String? badge;

  const _GalleryItem({
    required this.label,
    required this.child,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = this.badge;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: FiguresGallery._imageSize,
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: FiguresGallery._imageSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child,
                    if (badge != null)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
