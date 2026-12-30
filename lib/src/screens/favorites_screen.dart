import 'package:flutter/material.dart';
import 'package:rootfox_core/rootfox_core.dart';

import '../i18n.dart';
import '../models/headline_entry.dart';
import '../services/settings_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    super.key,
    required this.locale,
    required this.settings,
    required this.onSelectEntry,
    required this.onDelete,
  });

  final String locale;
  final SettingsService settings;
  final Future<void> Function(HeadlineEntry entry) onSelectEntry;
  final Future<void> Function(String id) onDelete;

  @override
  State<FavoritesScreen> createState() => FavoritesScreenState();
}

class FavoritesScreenState extends State<FavoritesScreen> {
  List<HeadlineEntry> _favorites = [];

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final favorites = await widget.settings.loadFavorites();
    if (mounted) {
      setState(() => _favorites = favorites);
    }
  }

  Future<void> _delete(String id) async {
    await widget.onDelete(id);
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;

    return Scaffold(
      backgroundColor: RootFoxColors.bg,
      appBar: AppBar(
        backgroundColor: RootFoxColors.bg,
        foregroundColor: RootFoxColors.ink,
        title: Text(tr(locale, 'liked')),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_favorites.isEmpty)
            Text(
              tr(locale, 'likedEmpty'),
              style: const TextStyle(color: RootFoxColors.muted),
            )
          else
            ..._favorites.map(
              (entry) => Card(
                color: RootFoxColors.surface,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    entry.preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: RootFoxColors.ink, fontSize: 14),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: RootFoxColors.muted, semanticLabel: tr(locale, 'remove')),
                    onPressed: () => _delete(entry.id),
                  ),
                  onTap: () => widget.onSelectEntry(entry),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
