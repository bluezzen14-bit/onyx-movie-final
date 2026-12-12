import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';
import 'admin_panel.dart';

Map<String, dynamic>? asMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), val));
  }
  return null;
}

class DownloadTask {
  final String id;
  final String title;
  final String vj;
  double progress;
  int receivedBytes;
  int totalBytes;
  bool completed;
  String filePath;

  DownloadTask({
    required this.id,
    required this.title,
    required this.vj,
    this.progress = 0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.completed = false,
    this.filePath = '',
  });
}

class DownloadManager {
  static final ValueNotifier<List<DownloadTask>> tasks =
      ValueNotifier<List<DownloadTask>>([]);

  static Future<void> startDownload(
    BuildContext context,
    String id,
    Map<String, dynamic> item,
  ) async {
    final url = (item['videoUrl'] ?? '').toString().trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No video file attached to this title')),
      );
      return;
    }

    await [
      Permission.storage,
      Permission.videos,
      Permission.notification,
    ].request();

    final prefs = await SharedPreferences.getInstance();
    final saveToGallery = prefs.getBool('saveToGallery') ?? true;

    Directory targetDir;
    if (saveToGallery && Platform.isAndroid) {
      targetDir = Directory('/storage/emulated/0/Download/Onyx Movies');
    } else {
      final appDir = await getApplicationDocumentsDirectory();
      targetDir = Directory('${appDir.path}/Onyx Movies');
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final safeTitle = (item['title'] ?? 'video')
        .toString()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim();
    final savePath = '${targetDir.path}/$safeTitle.mp4';

    final task = DownloadTask(
      id: id,
      title: (item['title'] ?? 'Movie').toString(),
      vj: (item['vj'] ?? 'VJ').toString(),
      filePath: savePath,
    );

    tasks.value = [...tasks.value.where((t) => t.id != id), task];

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Downloading "${task.title}"...')),
      );
    }

    try {
      await Dio().download(
        url,
        savePath,
        onReceiveProgress: (received, total) {
          task.receivedBytes = received;
          task.totalBytes = total > 0 ? total : received;
          task.progress = total > 0 ? received / total : 0.5;
          tasks.value = [...tasks.value];
        },
      );
      task.completed = true;
      task.progress = 1.0;
      tasks.value = [...tasks.value];
    } catch (e) {
      tasks.value = tasks.value.where((t) => t.id != id).toList();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }
}

class MainNav extends StatefulWidget {
  final String email;
  final bool isAdmin;

  const MainNav({super.key, required this.email, required this.isAdmin});

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const CatalogListPage(contentType: 'movie', pageTitle: 'Movies'),
      const CatalogListPage(contentType: 'series', pageTitle: 'Series'),
      const DownloadPage(),
      ProfilePage(email: widget.email, isAdmin: widget.isAdmin),
    ];

    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: Container(
        color: const Color(0xFF0A364B),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, Icons.home_rounded, 'Home'),
            _navItem(1, Icons.movie_creation_outlined, 'Movies'),
            _navItem(2, Icons.live_tv_rounded, 'Series'),
            _navItem(3, Icons.download_for_offline_outlined, 'Download'),
            _navItem(4, Icons.person_outline, 'Profile'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final active = _idx == i;
    return GestureDetector(
      onTap: () => setState(() => _idx = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? kYellow.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? kYellow : Colors.white60, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? kYellow : Colors.white60,
                fontSize: 10,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<MapEntry<String, Map<String, dynamic>>> _allItems = [];
  List<String> _favs = [];
  int _bannerIndex = 0;
  final PageController _bannerCtrl = PageController();

  @override
  void initState() {
    super.initState();
    _loadFavs();
    FirebaseDatabase.instance.ref('movies').onValue.listen((event) {
      final raw = asMap(event.snapshot.value);
      if (raw == null || !mounted) return;
      final list = <MapEntry<String, Map<String, dynamic>>>[];
      for (final e in raw.entries) {
        final m = asMap(e.value);
        if (m != null) list.add(MapEntry(e.key, m));
      }
      list.sort((a, b) {
        final ta = (a.value['createdAt'] ?? 0) as num;
        final tb = (b.value['createdAt'] ?? 0) as num;
        return tb.compareTo(ta);
      });
      setState(() => _allItems = list);
    });
  }

  Future<void> _loadFavs() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _favs = p.getStringList('favs') ?? []);
  }

  Future<void> _toggleFav(String id) async {
    final p = await SharedPreferences.getInstance();
    final updated = [..._favs];
    if (updated.contains(id)) {
      updated.remove(id);
    } else {
      updated.add(id);
    }
    await p.setStringList('favs', updated);
    if (mounted) setState(() => _favs = updated);
  }

  @override
  void dispose() {
    _bannerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bannerItems = _allItems.take(7).toList();
    final latestReleases = _allItems
        .where((e) => (e.value['type'] ?? 'movie') == 'movie')
        .toList();
    final latestSeries = _allItems
        .where((e) => (e.value['type'] ?? 'movie') == 'series')
        .toList();
    final trendingMovies = _allItems
        .where((e) =>
            (e.value['section'] ?? '').toString().toLowerCase() == 'trending' ||
            (e.value['type'] ?? 'movie') == 'movie')
        .toList();
    final animations = _allItems
        .where((e) =>
            (e.value['genre'] ?? '')
                .toString()
                .toLowerCase()
                .contains('animation') ||
            (e.value['section'] ?? '').toString().toLowerCase() ==
                'animations')
        .toList();
    final indianMovies = _allItems
        .where((e) =>
            (e.value['genre'] ?? '')
                .toString()
                .toLowerCase()
                .contains('indian') ||
            (e.value['section'] ?? '').toString().toLowerCase() ==
                'indian movies')
        .toList();

    return SafeArea(
      child: Column(
        children: [
          // iOS 27 Liquid Glass Search Bar + Notifications + Downloads
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchAndCatPage()),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.search, color: Colors.white, size: 19),
                              SizedBox(width: 8),
                              Text(
                                'Search movies, VJs, genres...',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _glassActionBtn(
                  Icons.notifications_none_rounded,
                  () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications')),
                  ),
                ),
                const SizedBox(width: 8),
                _glassActionBtn(
                  Icons.download_rounded,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DownloadPage()),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _allItems.isEmpty
                ? const Center(child: IPhoneLoader(size: 26))
                : ListView(
                    children: [
                      // Center 7-item Banner
                      SizedBox(
                        height: 360,
                        child: PageView.builder(
                          controller: _bannerCtrl,
                          itemCount: bannerItems.length,
                          onPageChanged: (i) => setState(() => _bannerIndex = i),
                          itemBuilder: (context, i) {
                            final id = bannerItems[i].key;
                            final m = bannerItems[i].value;
                            final isFav = _favs.contains(id);
                            return GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerPage(id: id, movie: m),
                                ),
                              ),
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: kSkyCard,
                                  image: (m['posterUrl'] ?? '')
                                          .toString()
                                          .isNotEmpty
                                      ? DecorationImage(
                                          image: NetworkImage(
                                            m['posterUrl'].toString(),
                                          ),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black12,
                                        kSkyBg.withValues(alpha: 0.96),
                                      ],
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          _badge(
                                            (m['vj'] ?? 'VJ').toString(),
                                            kYellow,
                                            Colors.black,
                                          ),
                                          const SizedBox(width: 6),
                                          _badge(
                                            (m['genre'] ?? 'Action').toString(),
                                            Colors.white24,
                                            Colors.white,
                                          ),
                                          const SizedBox(width: 6),
                                          _badge(
                                            (m['year'] ?? '2026').toString(),
                                            Colors.white24,
                                            Colors.white,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        (m['title'] ?? '').toString(),
                                        style: const TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (m['description'] ?? '').toString(),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          ElevatedButton.icon(
                                            onPressed: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => PlayerPage(
                                                  id: id,
                                                  movie: m,
                                                ),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.play_arrow,
                                              color: Colors.black,
                                            ),
                                            label: const Text(
                                              'Watch Now',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: kYellow,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          IconButton(
                                            onPressed: () => _toggleFav(id),
                                            icon: Icon(
                                              isFav
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: isFav
                                                  ? Colors.redAccent
                                                  : Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          bannerItems.length,
                          (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _bannerIndex == i ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color:
                                  _bannerIndex == i ? kYellow : Colors.white30,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      _horizontalRow('Latest Release', latestReleases),
                      _horizontalRow('Latest Series', latestSeries),
                      _horizontalRow('Trending Movies', trendingMovies),
                      _horizontalRow('Animations', animations),
                      _horizontalRow('Indian Movies', indianMovies),
                      const SizedBox(height: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _glassActionBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white30),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _horizontalRow(
    String title,
    List<MapEntry<String, Map<String, dynamic>>> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeeMoreGridPage(title: title, items: items),
                  ),
                ),
                child: const Text(
                  'See More',
                  style: TextStyle(
                    color: kYellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 175,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final id = items[i].key;
              final m = items[i].value;
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerPage(id: id, movie: m),
                  ),
                ),
                child: Container(
                  width: 112,
                  margin: const EdgeInsets.only(right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                (m['posterUrl'] ?? '').toString(),
                                width: 112,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 112,
                                  color: kSkyCard,
                                  child: const Icon(Icons.movie),
                                ),
                              ),
                            ),
                            // VJ name in the upper-right corner
                            Positioned(
                              top: 5,
                              right: 5,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: kYellow,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  (m['vj'] ?? 'VJ').toString(),
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        (m['title'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SearchAndCatPage extends StatefulWidget {
  const SearchAndCatPage({super.key});

  @override
  State<SearchAndCatPage> createState() => _SearchAndCatPageState();
}

class _SearchAndCatPageState extends State<SearchAndCatPage> {
  List<String> _vjs = [];
  List<String> _genres = [];
  List<MapEntry<String, Map<String, dynamic>>> _all = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    FirebaseDatabase.instance.ref('vjs').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        setState(() {
          _vjs = raw.values
              .map((v) => asMap(v)?['name']?.toString() ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
        });
      }
    });
    FirebaseDatabase.instance.ref('genres').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        setState(() {
          _genres = raw.values
              .map((v) => asMap(v)?['name']?.toString() ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
        });
      }
    });
    FirebaseDatabase.instance.ref('movies').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        final list = <MapEntry<String, Map<String, dynamic>>>[];
        for (final entry in raw.entries) {
          final m = asMap(entry.value);
          if (m != null) list.add(MapEntry(entry.key, m));
        }
        setState(() => _all = list);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final matches = _query.isEmpty
        ? <MapEntry<String, Map<String, dynamic>>>[]
        : _all.where((e) {
            final q = _query.toLowerCase();
            return (e.value['title'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(q) ||
                (e.value['vj'] ?? '').toString().toLowerCase().contains(q) ||
                (e.value['genre'] ?? '').toString().toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: TextField(
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Search movies, VJs, genres...',
            border: InputBorder.none,
          ),
        ),
      ),
      body: _query.isNotEmpty
          ? SeeMoreGridBody(items: matches)
          : DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    indicatorColor: kYellow,
                    labelColor: kYellow,
                    tabs: [
                      Tab(text: 'VJ CATEGORY'),
                      Tab(text: 'GENRES'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _chipGrid(_vjs, 'vj'),
                        _chipGrid(_genres, 'genre'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _chipGrid(List<String> names, String filterType) {
    if (names.isEmpty) return const Center(child: IPhoneLoader());
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: names.length,
      itemBuilder: (context, i) {
        final name = names[i];
        final filtered = _all.where((e) {
          final val = (e.value[filterType] ?? '').toString().toLowerCase();
          return val == name.toLowerCase();
        }).toList();
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SeeMoreGridPage(title: name, items: filtered),
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: kGlass,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        );
      },
    );
  }
}

class CatalogListPage extends StatefulWidget {
  final String contentType;
  final String pageTitle;

  const CatalogListPage({
    super.key,
    required this.contentType,
    required this.pageTitle,
  });

  @override
  State<CatalogListPage> createState() => _CatalogListPageState();
}

class _CatalogListPageState extends State<CatalogListPage> {
  List<MapEntry<String, Map<String, dynamic>>> _items = [];

  @override
  void initState() {
    super.initState();
    FirebaseDatabase.instance.ref('movies').onValue.listen((event) {
      final raw = asMap(event.snapshot.value);
      if (raw == null || !mounted) return;
      final list = <MapEntry<String, Map<String, dynamic>>>[];
      for (final e in raw.entries) {
        final m = asMap(e.value);
        if (m != null && (m['type'] ?? 'movie') == widget.contentType) {
          list.add(MapEntry(e.key, m));
        }
      }
      list.sort((a, b) {
        final ta = (a.value['createdAt'] ?? 0) as num;
        final tb = (b.value['createdAt'] ?? 0) as num;
        return tb.compareTo(ta);
      });
      setState(() => _items = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              widget.pageTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _items.isEmpty
                ? const Center(child: IPhoneLoader())
                : SeeMoreGridBody(items: _items),
          ),
        ],
      ),
    );
  }
}

class SeeMoreGridPage extends StatelessWidget {
  final String title;
  final List<MapEntry<String, Map<String, dynamic>>> items;

  const SeeMoreGridPage({super.key, required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent),
      body: SeeMoreGridBody(items: items),
    );
  }
}

class SeeMoreGridBody extends StatelessWidget {
  final List<MapEntry<String, Map<String, dynamic>>> items;

  const SeeMoreGridBody({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(child: Text('No items found'));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.62,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final id = items[i].key;
        final m = items[i].value;
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PlayerPage(id: id, movie: m)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        (m['posterUrl'] ?? '').toString(),
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: kSkyCard),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: kYellow,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          (m['vj'] ?? 'VJ').toString(),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (m['title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PlayerPage extends StatefulWidget {
  final String id;
  final Map<String, dynamic> movie;
  final String? localFilePath;

  const PlayerPage({
    super.key,
    required this.id,
    required this.movie,
    this.localFilePath,
  });

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? _ctrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _setupPlayer();
  }

  Future<void> _setupPlayer() async {
    try {
      VideoPlayerController controller;
      if (widget.localFilePath != null &&
          File(widget.localFilePath!).existsSync()) {
        controller = VideoPlayerController.file(File(widget.localFilePath!));
      } else {
        final url = (widget.movie['videoUrl'] ?? '').toString().trim();
        controller = VideoPlayerController.networkUrl(Uri.parse(url));
      }
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _ctrl = controller;
        _loading = false;
      });
      await controller.play();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.movie;
    final videoUrl = (m['videoUrl'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          (m['title'] ?? '').toString(),
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          // Cast Feature Button
          IconButton(
            tooltip: 'Cast to TV / External Player',
            icon: const Icon(Icons.cast_rounded, color: kYellow),
            onPressed: () {
              if (videoUrl.isNotEmpty) {
                Share.share(
                  'Cast / Watch ${m['title']}: $videoUrl',
                  subject: 'Cast to TV',
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _loading
                ? const Center(child: IPhoneLoader(size: 28))
                : (_ctrl != null && _ctrl!.value.isInitialized
                    ? GestureDetector(
                        onTap: () {
                          setState(() {
                            _ctrl!.value.isPlaying
                                ? _ctrl!.pause()
                                : _ctrl!.play();
                          });
                        },
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            VideoPlayer(_ctrl!),
                            VideoProgressIndicator(_ctrl!, allowScrubbing: true),
                          ],
                        ),
                      )
                    : Container(
                        color: Colors.black,
                        child: const Center(
                          child: Icon(Icons.videocam_off, size: 42),
                        ),
                      )),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (m['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${m['vj'] ?? 'VJ'} • ${m['genre'] ?? 'Genre'} • Released: ${m['year'] ?? '2026'}',
                  style: const TextStyle(color: kYellow, fontSize: 12),
                ),
                if ((m['season'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Season: ${m['season']}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'Casts: ${m['casts'] ?? 'N/A'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  (m['description'] ?? '').toString(),
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () => DownloadManager.startDownload(
                      context,
                      widget.id,
                      m,
                    ),
                    icon: const Icon(Icons.download, color: Colors.black),
                    label: const Text(
                      'DOWNLOAD MOVIE / EPISODE',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(backgroundColor: kYellow),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DownloadPage extends StatelessWidget {
  const DownloadPage({super.key});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Downloads (Onyx Movies Folder)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const TabBar(
              indicatorColor: kYellow,
              labelColor: kYellow,
              tabs: [
                Tab(text: 'Downloading'),
                Tab(text: 'Downloaded'),
              ],
            ),
            Expanded(
              child: ValueListenableBuilder<List<DownloadTask>>(
                valueListenable: DownloadManager.tasks,
                builder: (context, allTasks, _) {
                  final active = allTasks.where((t) => !t.completed).toList();
                  final done = allTasks.where((t) => t.completed).toList();
                  return TabBarView(
                    children: [
                      active.isEmpty
                          ? const Center(child: Text('No active downloads'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: active.length,
                              itemBuilder: (_, i) {
                                final t = active[i];
                                return Card(
                                  child: ListTile(
                                    title: Text(t.title),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 6),
                                        LinearProgressIndicator(
                                          value: t.progress,
                                          color: kYellow,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${_formatBytes(t.receivedBytes)} / ${_formatBytes(t.totalBytes)} (${(t.progress * 100).toStringAsFixed(0)}%)',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                      done.isEmpty
                          ? const Center(child: Text('No completed downloads'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: done.length,
                              itemBuilder: (_, i) {
                                final t = done[i];
                                return Card(
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.play_circle_fill,
                                      color: kYellow,
                                    ),
                                    title: Text(t.title),
                                    subtitle: Text(
                                      'Saved in Onyx Movies • ${_formatBytes(t.totalBytes)}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PlayerPage(
                                          id: t.id,
                                          movie: {
                                            'title': t.title,
                                            'vj': t.vj,
                                          },
                                          localFilePath: t.filePath,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final String email;
  final bool isAdmin;

  const ProfilePage({super.key, required this.email, required this.isAdmin});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _saveToGallery = true;
  bool _highSpeed = true;
  bool _biometric = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _saveToGallery = p.getBool('saveToGallery') ?? true;
      _highSpeed = p.getBool('highSpeed') ?? true;
      _biometric = p.getBool('biometricEnabled') ?? false;
    });
  }

  Future<void> _setSixDigitPasscode() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Set 6-Digit Security Passcode'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'Enter 6 digits'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.length == 6) {
                final p = await SharedPreferences.getInstance();
                await p.setString('passcode', ctrl.text);
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: kYellow,
                child: Icon(Icons.person, color: Colors.black, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isAdmin ? 'ONYX ADMIN' : 'ONYX MEMBER',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      widget.email,
                      style: const TextStyle(color: kYellow, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.isAdmin)
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
              ),
              icon: const Icon(Icons.admin_panel_settings, color: Colors.black),
              label: const Text(
                'ADMIN DASHBOARD PRO (100% WORKING)',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(backgroundColor: kYellow),
            ),
          const Divider(height: 28),
          ListTile(
            leading: const Icon(Icons.system_update, color: kYellow),
            title: const Text('New Release Update'),
            subtitle: const Text('Onyx Movies v1.0.0 (Latest Build)'),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You are on the latest version!')),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.folder_special, color: kYellow),
            title: const Text('Save Downloads to Gallery / Downloads Folder'),
            subtitle: Text(
              _saveToGallery
                  ? 'Saving to Download/Onyx Movies'
                  : 'Playing offline inside Onyx Movies only',
            ),
            value: _saveToGallery,
            onChanged: (v) async {
              final p = await SharedPreferences.getInstance();
              await p.setBool('saveToGallery', v);
              setState(() => _saveToGallery = v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.star_rate, color: kYellow),
            title: const Text('Rate Us'),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Thanks for rating Onyx Movies 5★!')),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.share, color: kYellow),
            title: const Text('Share App'),
            onTap: () => Share.share(
              'Download Onyx Movies for the latest VJ translated movies & series!',
            ),
          ),
          const Divider(height: 24),
          const Text(
            'SETTINGS & SECURITY',
            style: TextStyle(color: kYellow, fontWeight: FontWeight.bold),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: isDarkModeNotifier,
            builder: (_, isDark, __) => SwitchListTile(
              title: const Text('Dark Mode / Sky Blue Light Mode'),
              value: isDark,
              onChanged: (v) async {
                final p = await SharedPreferences.getInstance();
                await p.setBool('darkMode', v);
                isDarkModeNotifier.value = v;
              },
            ),
          ),
          SwitchListTile(
            title: const Text('High Speed Downloads'),
            value: _highSpeed,
            onChanged: (v) async {
              final p = await SharedPreferences.getInstance();
              await p.setBool('highSpeed', v);
              setState(() => _highSpeed = v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.verified_user, color: kYellow),
            title: const Text('Allow All Permissions'),
            onTap: () async {
              await [
                Permission.storage,
                Permission.videos,
                Permission.photos,
                Permission.notification,
              ].request();
            },
          ),
          ListTile(
            leading: const Icon(Icons.pin, color: kYellow),
            title: const Text('Security: Set 6-Digit Passcode'),
            onTap: _setSixDigitPasscode,
          ),
          SwitchListTile(
            title: const Text('Biometric / Face ID Unlock'),
            value: _biometric,
            onChanged: (v) async {
              final p = await SharedPreferences.getInstance();
              await p.setBool('biometricEnabled', v);
              setState(() => _biometric = v);
            },
          ),
          const Divider(height: 24),
          const Text(
            'CONTACT US',
            style: TextStyle(color: kYellow, fontWeight: FontWeight.bold),
          ),
          ListTile(
            leading: const Icon(Icons.email, color: kYellow),
            title: const Text('mugabibenjamin14@gmail.com'),
            onTap: () => launchUrl(Uri.parse('mailto:mugabibenjamin14@gmail.com')),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt, color: kYellow),
            title: const Text('Instagram: @onyxmovies'),
            onTap: () => launchUrl(
              Uri.parse('https://instagram.com/onyxmovies'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.facebook, color: kYellow),
            title: const Text('Facebook: onyx movies14'),
            onTap: () => launchUrl(
              Uri.parse('https://facebook.com/onyxmovies14'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.alternate_email, color: kYellow),
            title: const Text('X / Twitter: @onyxmovies'),
            onTap: () => launchUrl(
              Uri.parse('https://x.com/onyxmovies'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.remove('email');
              try {
                await FirebaseAuth.instance.signOut();
              } catch (_) {}
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
