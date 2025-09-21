import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class SettingsPage extends StatelessWidget {
  final List<Color> _colors = [
    Colors.blueAccent,
    Colors.redAccent,
    Colors.greenAccent,
    Colors.orangeAccent,
    Colors.purpleAccent,
    Colors.tealAccent,
    Colors.pinkAccent,
    Colors.amberAccent,
    Colors.indigoAccent,
    Colors.limeAccent,
    Colors.cyanAccent,
    Colors.deepOrangeAccent,
    Colors.deepPurpleAccent,
    Colors.yellowAccent,
    Colors.brown,
  ].map((color) => ColorScheme.fromSeed(seedColor: color).primary).toList();

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Scaffold(
          appBar: AppBar(
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Theme.of(context).colorScheme.surface,
            title: Semantics(
              label: 'Settings Page Title',
              child: Text(
                "Settings",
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
          body: Container(
            color: Theme.of(context).colorScheme.surface,
            child: ListView(
              padding: EdgeInsets.all(16),
              children: [
                _buildSectionHeader(context, "Appearance", Icons.palette),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Theme Mode",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        SizedBox(height: 12),
                        _buildThemeModeTile(context, themeProvider, "Light", ThemeMode.light, Icons.light_mode),
                        _buildThemeModeTile(context, themeProvider, "Dark", ThemeMode.dark, Icons.dark_mode),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Primary Color",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: _colors.map((color) {
                            final isSelected = themeProvider.accentColor.value == color.value;
                            return GestureDetector(
                              onTap: () => themeProvider.setAccentColor(color),
                              child: AnimatedContainer(
                                duration: Duration(milliseconds: 200),
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                  border: Border.all(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.9)
                                        : Theme.of(context).colorScheme.outlineVariant,
                                    width: isSelected ? 3 : 1.5,
                                  ),
                                  boxShadow: [
                                    if (isSelected)
                                      BoxShadow(
                                        color: color.withOpacity(0.4),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                        offset: Offset(0, 2),
                                      ),
                                  ],
                                ),
                                child: isSelected
                                    ? Icon(
                                        Icons.check,
                                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                                        size: 24,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                _buildSectionHeader(context, "General", Icons.settings),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                    title: Semantics(
                      label: 'About',
                      child: Text(
                        "About",
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                    trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: "Sajeevadhara",
                        applicationVersion: "2.00",
                        applicationLegalese: "© 2025 sunil_giduturi",
                      );
                    },
                  ),
                ),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: Icon(Icons.privacy_tip, color: Theme.of(context).colorScheme.primary),
                    title: Semantics(
                      label: 'Privacy Policy',
                      child: Text(
                        "Privacy Policy",
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                    trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text("Privacy Policy"),
                          content: Text(
                            "Sajeevadhara fetches song data from our Google Cloud server to provide lyrics and search features. No personal data is collected or stored beyond local favorites and recent songs, which are saved on your device via SharedPreferences. We respect your privacy and ensure data is only used to enhance your experience.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text("Close"),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8, left: 8),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
          SizedBox(width: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeModeTile(BuildContext context, ThemeProvider themeProvider, String title, ThemeMode mode, IconData icon) {
    final isSelected = themeProvider.themeMode == mode;
    return ListTile(
      leading: Icon(icon,
          color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
      title: Semantics(
        label: 'Theme Mode: $title',
        child: Text(
          title,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
              ),
        ),
      ),
      trailing: isSelected ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary) : null,
      onTap: () {
        if (mode == ThemeMode.light || mode == ThemeMode.dark) {
          themeProvider.toggleTheme(mode == ThemeMode.dark);
        } else {
          themeProvider.toggleTheme(MediaQuery.of(context).platformBrightness == Brightness.dark);
        }
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isSelected ? Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5) : null,
    );
  }
}