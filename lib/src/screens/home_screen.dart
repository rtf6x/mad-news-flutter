import 'package:flutter/material.dart';
import 'package:rootfox_core/rootfox_core.dart';

import '../i18n.dart';
import '../models/headline_entry.dart';
import '../services/screenshot_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.feedback,
    required this.locale,
    required this.entry,
    required this.isLiked,
    required this.blockGenerate,
    required this.onGenerateNew,
    required this.onToggleLike,
    required this.onOpenFavorites,
    required this.onOpenSidePanel,
  });

  final FeedbackSnackBarController feedback;
  final String locale;
  final HeadlineEntry entry;
  final bool isLiked;
  final bool blockGenerate;
  final VoidCallback onGenerateNew;
  final VoidCallback onToggleLike;
  final VoidCallback onOpenFavorites;
  final VoidCallback onOpenSidePanel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey _captureKey = GlobalKey();
  bool _sharing = false;

  Future<void> shareHeadline() async {
    if (_sharing) {
      return;
    }
    final locale = widget.locale;
    final ticket = widget.feedback.begin(widget.entry.id);
    setState(() => _sharing = true);
    try {
      final bytes = await ScreenshotService.capturePng(_captureKey);
      if (bytes == null || !mounted) {
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.share),
                  title: Text(tr(locale, 'shareImage')),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final box = context.findRenderObject() as RenderBox?;
                    final origin = box != null
                        ? box.localToGlobal(Offset.zero) & box.size
                        : null;
                    await ScreenshotService.sharePng(
                      bytes,
                      sharePositionOrigin: origin,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.save_alt),
                  title: Text(tr(locale, 'saveToPhotos')),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await ScreenshotService.savePngToGallery(bytes);
                    if (mounted) {
                      widget.feedback.confirm(ticket, tr(locale, 'savedToPhotos'));
                    }
                  },
                ),
              ],
            ),
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  Widget _refreshButton(VoidCallback? generate) {
    final label = tr(widget.locale, 'tooltip.newHeadline');
    return IconButton.filled(
      onPressed: generate,
      icon: Icon(Icons.refresh, semanticLabel: label),
      style: IconButton.styleFrom(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.black87,
        disabledForegroundColor: Colors.white38,
        fixedSize: const Size.square(48),
        iconSize: 28,
        visualDensity: VisualDensity.standard,
        shape: const CircleBorder(),
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: Colors.white, width: 2)
              : BorderSide.none,
        ),
      ),
    );
  }

  Widget _headlineText(String text, {EdgeInsetsGeometry? padding}) {
    return Padding(
      padding:
          padding ?? const EdgeInsets.only(bottom: 10, left: 20, right: 20),
      child: Text(
        text,
        softWrap: true,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          backgroundColor: Colors.black87,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final locale = widget.locale;
    final width = MediaQuery.sizeOf(context).width;
    final generate = widget.blockGenerate ? null : widget.onGenerateNew;

    final scaffold = Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          RepaintBoundary(
            key: _captureKey,
            child: GestureDetector(
              // The button owns the semantic action; background taps still work.
              excludeFromSemantics: true,
              onTap: generate,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black,
                  image: DecorationImage(
                    image: AssetImage(entry.asset),
                    fit: BoxFit.cover,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          container: true,
                          liveRegion: true,
                          excludeSemantics: true,
                          label: '${entry.person} ${entry.action} ${entry.conclusion}'
                              .trim(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _headlineText(
                                entry.person,
                                padding: const EdgeInsets.only(
                                  top: 40,
                                  bottom: 10,
                                  left: 20,
                                  right: 20,
                                ),
                              ),
                              _headlineText(entry.action),
                              _headlineText(entry.conclusion),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 20, bottom: 20),
                          child: _refreshButton(generate),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: widget.onOpenFavorites,
                      icon: Icon(
                        Icons.bookmarks_outlined,
                        semanticLabel: tr(locale, 'tooltip.likedHeadlines'),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: widget.onToggleLike,
                          icon: Icon(
                            widget.isLiked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            semanticLabel: widget.isLiked
                                ? tr(locale, 'tooltip.unlike')
                                : tr(locale, 'tooltip.like'),
                            color: widget.isLiked
                                ? Colors.redAccent
                                : Colors.white,
                            size: 28,
                          ),
                        ),
                        IconButton(
                          onPressed: _sharing ? null : shareHeadline,
                          icon: Icon(
                            _sharing ? Icons.hourglass_top : Icons.share,
                            semanticLabel: tr(locale, 'tooltip.share'),
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: widget.onOpenSidePanel,
                      icon: Icon(
                        Icons.menu,
                        semanticLabel: tr(locale, 'tooltip.historySettings'),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return FeedbackSnackBarScope(
      controller: widget.feedback,
      bottomClearance: kMinInteractiveDimension + 12,
      child: scaffold,
    );
  }
}
