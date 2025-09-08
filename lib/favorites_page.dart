import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'search_provider.dart';
import 'lyrics_page.dart';
import 'telugu_text.dart';
import 'song_card.dart';

class FavoritesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final searchProvider = Provider.of<SearchProvider>(context);
    Color accentColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Semantics(
          label: 'Favorites Page Title',
          child: Text(
            "Favorites",
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        centerTitle: true,
      ),
      body: searchProvider.favoriteSongs.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: EdgeInsets.all(8),
              itemCount: searchProvider.favoriteSongs.length,
              itemBuilder: (context, index) {
                final song = searchProvider.favoriteSongs[index];
                return SongCard(
                  song: song,
                  searchProvider: searchProvider,
                  accentColor: accentColor,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => LyricsPage(song: song)),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 48, color: Theme.of(context).colorScheme.primary),
          SizedBox(height: 10),
          Text(
            "No favorite songs yet",
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}