import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'search_page.dart';
import 'favorites_page.dart';
import 'settings_page.dart';
import 'search_provider.dart';
import 'database_helper.dart';
import 'song_model.dart';
import 'theme_provider.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:lottie/lottie.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Remove Supabase initialization
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  List<Song>? _songs;
  double _syncProgress = 0.0;
  bool _isSplashVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(duration: const Duration(seconds: 2), vsync: this);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();
    _initializeAndSync();
  }

  @override
  void dispose() {
    _controller.dispose();
    DatabaseHelper.instance.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      DatabaseHelper.instance.close();
    }
  }

  Future<void> _initializeAndSync() async {
    debugPrint('Initializing and syncing...');
    try {
      setState(() => _syncProgress = 0.1);
      
      await DatabaseHelper.instance.database;
      setState(() => _syncProgress = 0.3);
      
      await DatabaseHelper.instance.syncWithPostgresAPI(
        onProgress: (progress) {
          setState(() => _syncProgress = 0.3 + (progress * 0.6));
        },
      );
      
      setState(() => _syncProgress = 0.9);
      
      final songs = await DatabaseHelper.instance.getAllSongs();
      setState(() => {
        _songs = songs,
        _syncProgress = 1.0,
      });
      
      debugPrint('Sync complete with ${songs.length} songs');
    } catch (e) {
      setState(() => {
        _songs = [],
        _syncProgress = 1.0,
      });
      debugPrint('Sync failed: $e');
    }

    await Future.delayed(const Duration(seconds: 4) - const Duration(seconds: 2));
    if (mounted) {
      setState(() => _isSplashVisible = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          final theme = themeProvider.themeMode == ThemeMode.dark
              ? ThemeData.dark(useMaterial3: true).copyWith(
                  colorScheme: ColorScheme.fromSeed(
                    seedColor: themeProvider.accentColor,
                    brightness: Brightness.dark,
                  ),
                )
              : ThemeData.light(useMaterial3: true).copyWith(
                  colorScheme: ColorScheme.fromSeed(seedColor: themeProvider.accentColor),
                );

          final splashTextColor = themeProvider.themeMode == ThemeMode.dark
              ? theme.colorScheme.onSurface
              : themeProvider.accentColor;

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            themeMode: themeProvider.themeMode,
            theme: ThemeData.light(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.fromSeed(seedColor: themeProvider.accentColor),
            ),
            darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.fromSeed(
                seedColor: themeProvider.accentColor,
                brightness: Brightness.dark,
              ),
            ),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: _isSplashVisible && (_songs == null || _controller.isAnimating)
                  ? Scaffold(
                      key: const ValueKey('splash'),
                      backgroundColor: theme.colorScheme.surface,
                      body: Center(
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Lottie.asset(
                                'assets/animations/music_loading.json',
                                width: 200,
                                height: 200,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 10),
                              Semantics(
                                label: 'Sajeevadhara Mobile',
                                child: Column(
                                  children: [
                                    Text(
                                      'సజీవధార',
                                      style: TextStyle(
                                        fontFamily: 'NotoSansTelugu',
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                        color: splashTextColor,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Text(
                                      'Mobile',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: splashTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : (_songs != null && _songs!.isEmpty)
                      ? Scaffold(
                          key: const ValueKey('error'),
                          body: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.error, size: 48, color: Colors.red),
                                SizedBox(height: 16),
                                Text('Failed to load songs—check connection!'),
                                SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() => {
                                          _songs = null,
                                          _isSplashVisible = true,
                                        });
                                    _controller.forward();
                                    _initializeAndSync();
                                  },
                                  child: Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : MultiProvider(
                          key: const ValueKey('home'),
                          providers: [
                            ChangeNotifierProvider(create: (_) => SearchProvider(_songs!)),
                          ],
                          child: HomeScreen(songs: _songs!),
                        ),
            ),
          );
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final List<Song> songs;

  const HomeScreen({required this.songs});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      SearchPage(),
      FavoritesPage(),
      SettingsPage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: IndexedStack(
          key: ValueKey(_selectedIndex),
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_filled), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Favorites'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}