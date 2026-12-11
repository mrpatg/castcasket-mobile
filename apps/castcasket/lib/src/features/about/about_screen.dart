import 'package:material_ui/material_ui.dart';

/// Attribution required by the API terms (TMDB; JustWatch once watch
/// providers are shown).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'CastCasket shows whether the cast of a movie or show is still '
          'alive.\n\n'
          'This product uses the TMDB API but is not endorsed or certified by '
          'TMDB. Additional data from Wikidata.',
        ),
      ),
    );
  }
}
