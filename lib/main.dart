import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';


// ========== DATA MODELS ==========

class Character {
  final int id;
  final String name;
  final String status;
  final String species;
  final String type;
  final String gender;
  final Origin origin;
  final LocationCharacter location;
  final String image;
  final List<String> episode;
  final String url;
  final String created;

  Character({
    required this.id,
    required this.name,
    required this.status,
    required this.species,
    required this.type,
    required this.gender,
    required this.origin,
    required this.location,
    required this.image,
    required this.episode,
    required this.url,
    required this.created,
  });

  factory Character.fromJson(Map<String, dynamic> json) {
    return Character(
      id: json['id'],
      name: json['name'],
      status: json['status'],
      species: json['species'],
      type: json['type'] ?? '',
      gender: json['gender'],
      origin: Origin.fromJson(json['origin']),
      location: LocationCharacter.fromJson(json['location']),
      image: json['image'],
      episode: List<String>.from(json['episode']),
      url: json['url'],
      created: json['created'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'status': status,
      'species': species,
      'type': type,
      'gender': gender,
      'image': image,
      'url': url,
      'created': created,
    };
  }
}

class Origin {
  final String name;
  final String url;

  Origin({required this.name, required this.url});

  factory Origin.fromJson(Map<String, dynamic> json) {
    return Origin(
      name: json['name'],
      url: json['url'],
    );
  }
}

class LocationCharacter {
  final String name;
  final String url;

  LocationCharacter({required this.name, required this.url});

  factory LocationCharacter.fromJson(Map<String, dynamic> json) {
    return LocationCharacter(
      name: json['name'],
      url: json['url'],
    );
  }
}

class Location {
  final int id;
  final String name;
  final String type;
  final String dimension;
  final List<String> residents;
  final String url;
  final String created;

  Location({
    required this.id,
    required this.name,
    required this.type,
    required this.dimension,
    required this.residents,
    required this.url,
    required this.created,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      dimension: json['dimension'],
      residents: List<String>.from(json['residents']),
      url: json['url'],
      created: json['created'],
    );
  }
}

class Episode {
  final int id;
  final String name;
  final String airDate;
  final String episode;
  final List<String> characters;
  final String url;
  final String created;

  Episode({
    required this.id,
    required this.name,
    required this.airDate,
    required this.episode,
    required this.characters,
    required this.url,
    required this.created,
  });

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: json['id'],
      name: json['name'],
      airDate: json['air_date'],
      episode: json['episode'],
      characters: List<String>.from(json['characters']),
      url: json['url'],
      created: json['created'],
    );
  }
}

class ApiResponse<T> {
  final Info info;
  final List<T> results;

  ApiResponse({required this.info, required this.results});

  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) fromJson) {
    return ApiResponse<T>(
      info: Info.fromJson(json['info']),
      results: (json['results'] as List).map((item) => fromJson(item)).toList(),
    );
  }
}

class Info {
  final int count;
  final int pages;
  final String? next;
  final String? prev;

  Info({required this.count, required this.pages, this.next, this.prev});

  factory Info.fromJson(Map<String, dynamic> json) {
    return Info(
      count: json['count'],
      pages: json['pages'],
      next: json['next'],
      prev: json['prev'],
    );
  }
}

// ========== STORAGE SERVICE ==========

class StorageService {
  static const _favoritesKey = 'favorites';

  static Future<SharedPreferences> get _prefs async => await SharedPreferences.getInstance();

  static Future<void> saveFavorites(List<int> favorites) async {
    final prefs = await _prefs;
    await prefs.setStringList(_favoritesKey, favorites.map((id) => id.toString()).toList());
  }

  static Future<List<int>> loadFavorites() async {
    final prefs = await _prefs;
    final favoritesList = prefs.getStringList(_favoritesKey) ?? [];
    return favoritesList.map((id) => int.parse(id)).toList();
  }
}

// ========== API SERVICE ==========

class RickAndMortyService {
  static const String _baseUrl = 'https://rickandmortyapi.com/api';

  final http.Client client;

  RickAndMortyService(this.client);

  Future<ApiResponse<Character>> getCharacters(int page) async {
    final response = await client.get(Uri.parse('$_baseUrl/character?page=$page'));

    if (response.statusCode == 200) {
      return ApiResponse.fromJson(json.decode(response.body), (json) => Character.fromJson(json));
    } else {
      throw Exception('Failed to load characters');
    }
  }

  Future<ApiResponse<Location>> getLocations(int page) async {
    final response = await client.get(Uri.parse('$_baseUrl/location?page=$page'));

    if (response.statusCode == 200) {
      return ApiResponse.fromJson(json.decode(response.body), (json) => Location.fromJson(json));
    } else {
      throw Exception('Failed to load locations');
    }
  }

  Future<ApiResponse<Episode>> getEpisodes(int page) async {
    final response = await client.get(Uri.parse('$_baseUrl/episode?page=$page'));

    if (response.statusCode == 200) {
      return ApiResponse.fromJson(json.decode(response.body), (json) => Episode.fromJson(json));
    } else {
      throw Exception('Failed to load episodes');
    }
  }
}

// ========== STATE MANAGEMENT ==========

class AppModel with ChangeNotifier {
  final RickAndMortyService _service = RickAndMortyService(http.Client());

  List<Character> _characters = [];
  int _characterPage = 1;
  bool _charactersLoading = false;
  bool _charactersHasMore = true;

  List<Location> _locations = [];
  int _locationPage = 1;
  bool _locationsLoading = false;
  bool _locationsHasMore = true;

  List<Episode> _episodes = [];
  int _episodePage = 1;
  bool _episodesLoading = false;
  bool _episodesHasMore = true;

  List<int> _favoriteIds = [];
  List<Character> _favoriteCharacters = [];
  String _favoritesSortBy = 'name';

  bool _isDarkMode = false;

  AppModel() {
    _loadFavorites();
    loadCharacters();
    loadLocations();
    loadEpisodes();
  }

  List<Character> get characters => _characters;
  List<Location> get locations => _locations;
  List<Episode> get episodes => _episodes;
  List<Character> get favoriteCharacters => _getSortedFavorites();
  bool get isDarkMode => _isDarkMode;
  String get favoritesSortBy => _favoritesSortBy;

  bool get charactersLoading => _charactersLoading;
  bool get locationsLoading => _locationsLoading;
  bool get episodesLoading => _episodesLoading;

  bool get charactersHasMore => _charactersHasMore;
  bool get locationsHasMore => _locationsHasMore;
  bool get episodesHasMore => _episodesHasMore;

  bool isFavorite(int characterId) => _favoriteIds.contains(characterId);

  Future<void> loadCharacters() async {
    if (_charactersLoading || !_charactersHasMore) return;

    _charactersLoading = true;
    notifyListeners();

    try {
      final response = await _service.getCharacters(_characterPage);
      _characters.addAll(response.results);
      _charactersHasMore = response.info.next != null;
      _characterPage++;
      _updateFavoriteCharacters();
    } catch (e) {
      print('Error loading characters: $e');
      _charactersHasMore = false;
    } finally {
      _charactersLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadLocations() async {
    if (_locationsLoading || !_locationsHasMore) return;

    _locationsLoading = true;
    notifyListeners();

    try {
      final response = await _service.getLocations(_locationPage);
      _locations.addAll(response.results);
      _locationsHasMore = response.info.next != null;
      _locationPage++;
    } catch (e) {
      print('Error loading locations: $e');
      _locationsHasMore = false;
    } finally {
      _locationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadEpisodes() async {
    if (_episodesLoading || !_episodesHasMore) return;

    _episodesLoading = true;
    notifyListeners();

    try {
      final response = await _service.getEpisodes(_episodePage);
      _episodes.addAll(response.results);
      _episodesHasMore = response.info.next != null;
      _episodePage++;
    } catch (e) {
      print('Error loading episodes: $e');
      _episodesHasMore = false;
    } finally {
      _episodesLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadFavorites() async {
    _favoriteIds = await StorageService.loadFavorites();
    _updateFavoriteCharacters();
    notifyListeners();
  }

  void _updateFavoriteCharacters() {
    _favoriteCharacters = _characters.where((character) => _favoriteIds.contains(character.id)).toList();
  }

  List<Character> _getSortedFavorites() {
    List<Character> sorted = List.from(_favoriteCharacters);

    switch (_favoritesSortBy) {
      case 'name':
        sorted.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'status':
        sorted.sort((a, b) => a.status.compareTo(b.status));
        break;
    }

    return sorted;
  }

  void setFavoritesSort(String sortBy) {
    _favoritesSortBy = sortBy;
    notifyListeners();
  }

  void toggleFavorite(int characterId) {
    if (_favoriteIds.contains(characterId)) {
      _favoriteIds.remove(characterId);
    } else {
      _favoriteIds.add(characterId);
    }
    _updateFavoriteCharacters();
    StorageService.saveFavorites(_favoriteIds);
    notifyListeners();
  }

  void removeFavorite(int characterId) {
    _favoriteIds.remove(characterId);
    _updateFavoriteCharacters();
    StorageService.saveFavorites(_favoriteIds);
    notifyListeners();
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }
}

// ========== WIDGETS ==========

class CharacterCard extends StatelessWidget {
  final Character character;
  final VoidCallback onToggleFavorite;
  final bool isFavorite;

  const CharacterCard({
    super.key,
    required this.character,
    required this.onToggleFavorite,
    required this.isFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: NetworkImage(character.image),
          radius: 25,
        ),
        title: Text(
          character.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${character.status} - ${character.species}'),
            Text('Location: ${character.location.name}'),
          ],
        ),
        trailing: IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Icon(
              isFavorite ? Icons.star : Icons.star_border,
              color: isFavorite ? Colors.amber : Colors.grey,
              key: ValueKey<bool>(isFavorite),
            ),
          ),
          onPressed: onToggleFavorite,
        ),
      ),
    );
  }
}

class LocationCard extends StatelessWidget {
  final Location location;

  const LocationCard({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: Icon(
          Icons.location_on,
          color: Theme.of(context).colorScheme.primary,
          size: 30,
        ),
        title: Text(
          location.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${location.type}'),
            Text('Dimension: ${location.dimension}'),
            Text('Residents: ${location.residents.length}'),
          ],
        ),
      ),
    );
  }
}

class EpisodeCard extends StatelessWidget {
  final Episode episode;

  const EpisodeCard({super.key, required this.episode});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: Icon(
          Icons.tv,
          color: Theme.of(context).colorScheme.primary,
          size: 30,
        ),
        title: Text(
          episode.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Air Date: ${episode.airDate}'),
            Text('Episode: ${episode.episode}'),
            Text('Characters: ${episode.characters.length}'),
          ],
        ),
      ),
    );
  }
}

class GenericListScreen extends StatefulWidget {
  final String title;
  final Widget Function(BuildContext, int) itemBuilder;
  final int itemCount;
  final bool isLoading;
  final bool hasMore;
  final VoidCallback onLoadMore;
  final List<Widget>? actions;

  const GenericListScreen({
    super.key,
    required this.title,
    required this.itemBuilder,
    required this.itemCount,
    required this.isLoading,
    required this.hasMore,
    required this.onLoadMore,
    this.actions,
  });

  @override
  State<GenericListScreen> createState() => _GenericListScreenState();
}

class _GenericListScreenState extends State<GenericListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: widget.actions,
      ),
      body: ListView.builder(
        controller: _scrollController,
        itemCount: widget.itemCount + (widget.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == widget.itemCount) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: widget.hasMore
                    ? const CircularProgressIndicator()
                    : const Text('No more data'),
              ),
            );
          }
          return widget.itemBuilder(context, index);
        },
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

class CharacterListScreen extends StatelessWidget {
  const CharacterListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();

    return GenericListScreen(
      title: 'Characters',
      itemBuilder: (context, index) {
        final character = model.characters[index];
        return CharacterCard(
          character: character,
          isFavorite: model.isFavorite(character.id),
          onToggleFavorite: () => model.toggleFavorite(character.id),
        );
      },
      itemCount: model.characters.length,
      isLoading: model.charactersLoading,
      hasMore: model.charactersHasMore,
      onLoadMore: () => model.loadCharacters(),
    );
  }
}

class LocationListScreen extends StatelessWidget {
  const LocationListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();

    return GenericListScreen(
      title: 'Locations',
      itemBuilder: (context, index) => LocationCard(location: model.locations[index]),
      itemCount: model.locations.length,
      isLoading: model.locationsLoading,
      hasMore: model.locationsHasMore,
      onLoadMore: () => model.loadLocations(),
    );
  }
}

class EpisodeListScreen extends StatelessWidget {
  const EpisodeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();

    return GenericListScreen(
      title: 'Episodes',
      itemBuilder: (context, index) => EpisodeCard(episode: model.episodes[index]),
      itemCount: model.episodes.length,
      isLoading: model.episodesLoading,
      hasMore: model.episodesHasMore,
      onLoadMore: () => model.loadEpisodes(),
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => model.setFavoritesSort(value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'name', child: Text('Sort by Name')),
              const PopupMenuItem(value: 'status', child: Text('Sort by Status')),
            ],
          ),
        ],
      ),
      body: model.favoriteCharacters.isEmpty
          ? const Center(
        child: Text(
          'No favorites yet',
          style: TextStyle(fontSize: 18, color: Colors.grey),
        ),
      )
          : ListView.builder(
        itemCount: model.favoriteCharacters.length,
        itemBuilder: (context, index) {
          final character = model.favoriteCharacters[index];
          return CharacterCard(
            character: character,
            isFavorite: true,
            onToggleFavorite: () => model.removeFavorite(character.id),
          );
        },
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final _screens = [
    const CharacterListScreen(),
    const LocationListScreen(),
    const EpisodeListScreen(),
    const FavoritesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.red,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Characters',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: 'Locations',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.tv),
            label: 'Episodes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.star),
            label: 'Favorites',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.read<AppModel>().toggleTheme(),
        backgroundColor: Colors.red,
        child: Icon(
          context.watch<AppModel>().isDarkMode ? Icons.light_mode : Icons.dark_mode,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ========== MAIN APP ==========

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ChangeNotifierProvider(
      create: (context) => AppModel(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();

    return MaterialApp(
      title: 'Rick and Morty',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.red,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white70,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: Colors.red[800],
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white70,
        ),
      ),
      themeMode: model.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const MainNavigation(),
      debugShowCheckedModeBanner: false,
    );
  }
}