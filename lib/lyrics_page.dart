import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:animations/animations.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';
import 'song_model.dart';
import 'telugu_text.dart';

class LyricsPage extends StatefulWidget {
  final Song song;

  LyricsPage({required this.song});

  @override
  _LyricsPageState createState() => _LyricsPageState();
}

class _LyricsPageState extends State<LyricsPage> {
  double _fontSize = 20.0;

  String _getLyricsText() {
    return "Song No: ${widget.song.songNumber}\nName: ${widget.song.title}\n\n" +
        "Lyrics:\n" +
        widget.song.pallavi +
        "\n\n" +
        widget.song.charanam.join("\n\n") +
        "\n\nFrom the book: Sajeevadhara\n©Peniel Prayer Fellowship\nPithapuram - 533450\nAndhra Pradesh\nINDIA";
  }

  void _shareLyrics() {
    Share.share(_getLyricsText());
  }

  @override
  Widget build(BuildContext context) {
    Color primaryColor = Theme.of(context).colorScheme.primary;
    Color lyricsTextColor = Theme.of(context).colorScheme.onSurface;

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return PageTransitionSwitcher(
          duration: Duration(milliseconds: 400),
          transitionBuilder: (child, animation, secondaryAnimation) {
            return FadeThroughTransition(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            );
          },
          child: Scaffold(
            appBar: AppBar(
              title: Semantics(
                label: 'Song Number and Title',
                child: Text(
                  "#${widget.song.songNumber} ${widget.song.title}",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              leading: IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    themeProvider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                  ),
                  tooltip: themeProvider.themeMode == ThemeMode.dark ? "Switch to Light Mode" : "Switch to Dark Mode",
                  onPressed: () {
                    themeProvider.toggleTheme(themeProvider.themeMode != ThemeMode.dark);
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: MediaQuery.of(context).size.width * 0.05,
                              vertical: 10,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.star,
                                  color: primaryColor,
                                  size: _fontSize + 4,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Semantics(
                                    label: 'Pallavi',
                                    child: TeluguText(
                                      widget.song.pallavi,
                                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            color: primaryColor,
                                            fontSize: _fontSize + 2,
                                          ),
                                      maxLines: 10,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: widget.song.charanam.asMap().entries.map((entry) {
                              final index = entry.key;
                              final line = entry.value;
                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: MediaQuery.of(context).size.width * 0.05,
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${index + 1}. ",
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                            fontSize: _fontSize,
                                            color: lyricsTextColor,
                                          ),
                                    ),
                                    SizedBox(width: 4),
                                    Expanded(
                                      child: Semantics(
                                        label: 'Charanam ${index + 1}',
                                        child: TeluguText(
                                          line,
                                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                fontSize: _fontSize,
                                                height: 1.8,
                                                color: lyricsTextColor,
                                              ),
                                          maxLines: 5,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: BottomAppBar(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              color: Theme.of(context).colorScheme.surface,
              elevation: 3,
              shape: const CircularNotchedRectangle(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Icon(Icons.text_fields, size: 24, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  SizedBox(
                    width: 180,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4.0,
                        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8),
                        overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
                      ),
                      child: Slider(
                        value: _fontSize,
                        min: 20.0,
                        max: 40.0,
                        divisions: 8,
                        label: "${_fontSize.toInt()}",
                        onChanged: (double value) {
                          setState(() {
                            _fontSize = value.clamp(20.0, 40.0);
                          });
                        },
                        activeColor: Theme.of(context).colorScheme.primary,
                        inactiveColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _shareLyrics,
              tooltip: 'Share Lyrics',
              icon: Icon(Icons.share),
              label: Text('Share Lyrics'),
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.endContained,
          ),
        );
      },
    );
  }
}