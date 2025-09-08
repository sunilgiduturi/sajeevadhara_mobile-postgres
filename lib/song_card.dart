import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'search_provider.dart';
import 'song_model.dart';
import 'telugu_text.dart';

class SongCard extends StatelessWidget {
  final Song song;
  final SearchProvider searchProvider;
  final Color accentColor;
  final VoidCallback onTap;

  SongCard({
    required this.song,
    required this.searchProvider,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Card(
          color: Theme.of(context).colorScheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            title: Row(
              children: [
                Semantics(
                  label: 'Song Number: ${song.songNumber}',
                  child: Text(
                    "${song.songNumber}. ",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    label: 'Song Title: ${song.title}',
                    child: TeluguText(
                      song.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Semantics(
              label: 'Pallavi First Line',
              child: TeluguText(
                song.pallavi.split("\n").first,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            trailing: IconButton(
              icon: AnimatedSwitcher(
                duration: Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                child: Icon(
                  searchProvider.favoriteSongs.contains(song) ? Icons.favorite : Icons.favorite_border,
                  key: ValueKey(searchProvider.favoriteSongs.contains(song)),
                  color: accentColor,
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                searchProvider.toggleFavorite(song);
              },
              tooltip: "Toggle favorite",
            ),
          ),
        ),
      ),
    );
  }
}