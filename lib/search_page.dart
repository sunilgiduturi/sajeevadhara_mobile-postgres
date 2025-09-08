import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'search_provider.dart';
import 'lyrics_page.dart';
import 'song_model.dart';
import 'theme_provider.dart';
import 'telugu_text.dart';
import 'song_card.dart';

class SearchPage extends StatefulWidget {
  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with SingleTickerProviderStateMixin {
  TextEditingController _searchController = TextEditingController();
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  bool _isKeyboardOpen = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    )..forward();

    _slideAnimation = Tween(
      begin: Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _searchController.addListener(() {
      setState(() {
        _isKeyboardOpen = _searchController.text.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = Provider.of<SearchProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    Color accentColor = Theme.of(context).colorScheme.primary;
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        appBar: AppBar(
          surfaceTintColor: Colors.transparent,
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Semantics(
            label: 'Sajeevadhara Search Page Title',
            child: TeluguText(
              "Sajeevadhara",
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
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Semantics(
                label: 'Search by title, lyrics, or number',
                child: TextField(
                  controller: _searchController,
                  onChanged: (query) {
                    searchProvider.search(query);
                    if (_animationController.isAnimating) {
                      _animationController.stop();
                    }
                    _animationController.value = 0;
                    _animationController.forward();
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    hintText: "Search by title, lyrics, or number...",
                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    prefixIcon: AnimatedSwitcher(
                      duration: Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: IconButton(
                        key: ValueKey(_isKeyboardOpen),
                        icon: Icon(_isKeyboardOpen ? Icons.arrow_back : Icons.search, color: accentColor),
                        onPressed: () {
                          if (_isKeyboardOpen) {
                            _searchController.clear();
                            searchProvider.search('');
                            FocusScope.of(context).unfocus();
                          }
                        },
                      ),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              searchProvider.search('');
                            },
                            tooltip: "Clear search",
                          )
                        : null,
                  ),
                ),
              ),
            ),
            if (searchProvider.recentSongs.isNotEmpty)
              _buildSection("Recently Viewed", searchProvider.recentSongs, context, accentColor, isDarkMode),
            Expanded(
              child: searchProvider.filteredSongs.isEmpty
                  ? Center(
                      child: Text(
                        "No songs found",
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    )
                  : FadeTransition(
                      opacity: _animationController,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: ListView.builder(
                          padding: EdgeInsets.all(8),
                          cacheExtent: 1000,
                          physics: BouncingScrollPhysics(),
                          itemCount: searchProvider.filteredSongs.length,
                          itemBuilder: (context, index) {
                            final song = searchProvider.filteredSongs[index];
                            return SongCard(
                              song: song,
                              searchProvider: searchProvider,
                              accentColor: accentColor,
                              onTap: () {
                                searchProvider.addToRecent(song);
                                Navigator.push(
                                  context,
                                  _createPageRoute(LyricsPage(song: song)),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => themeProvider.toggleTheme(themeProvider.themeMode != ThemeMode.dark),
          child: Icon(
            themeProvider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
            color: Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: Theme.of(context).brightness == Brightness.dark ? 6.0 : 2.0,
          tooltip: "Toggle Theme",
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Song> songs, BuildContext context, Color accentColor, bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Semantics(
            label: 'Recently Viewed Section',
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ),
        ),
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.15,
          child: Padding(
            padding: EdgeInsets.only(left: 10),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(_createPageRoute(LyricsPage(song: song)));
                    },
                    child: Container(
                      width: 130,
                      margin: EdgeInsets.all(8),
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Semantics(
                                label: 'Song Title: ${song.title}',
                                child: TeluguText(
                                  song.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDarkMode ? Colors.black : Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 5),
                          Semantics(
                            label: 'Song Number: ${song.songNumber}',
                            child: Text(
                              "#${song.songNumber}",
                              style: TextStyle(
                                color: isDarkMode ? Colors.black87 : Colors.white70,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  PageRouteBuilder _createPageRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        var begin = Offset(1.0, 0.0);
        var end = Offset.zero;
        var curve = Curves.easeInOut;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        var offsetAnimation = animation.drive(tween);
        return SlideTransition(position: offsetAnimation, child: child);
      },
    );
  }
}