import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

const kBg = Color(0xFF0D3B4D);
const kCard = Color(0xFF133F50);
const kYellow = Color(0xFFF6C93D);
const kGlass = Color(0x33FFFFFF);

Map<String, dynamic>? _asStringMap(dynamic value) {
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return null;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  runApp(const OnyxApp());
}

class OnyxApp extends StatelessWidget {
  const OnyxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: kBg),
      home: const Splash(),
    );
  }
}

class IPhoneLoader extends StatefulWidget {
  const IPhoneLoader({super.key, this.size = 24});
  final double size;

  @override
  State<IPhoneLoader> createState() => _IPhoneLoaderState();
}

class _IPhoneLoaderState extends State<IPhoneLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: List.generate(12, (i) {
              final double opacity = ((_controller.value * 12 + i) % 12) / 12;
              return Transform.rotate(
                angle: i * 0.523599,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 2.5,
                    height: widget.size * 0.35,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2 + opacity * 0.8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () async {
      bool isAdmin = false;
      String email = '';
      try {
        final prefs = await SharedPreferences.getInstance();
        isAdmin = prefs.getBool('isAdmin') ?? false;
        email = prefs.getString('email') ?? '';
      } catch (_) {}
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainNav(isAdmin: isAdmin, email: email),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_circle_fill, color: kYellow, size: 70),
            SizedBox(height: 16),
            IPhoneLoader(size: 32),
            SizedBox(height: 12),
            Text(
              'ONYX MOVIES',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MainNav extends StatefulWidget {
  final bool isAdmin;
  final String email;

  const MainNav({super.key, required this.isAdmin, required this.email});

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const SearchCatPage(),
      const CategoryGridPage(),
      const DownloadPage(),
      ProfilePage(isAdmin: widget.isAdmin, email: widget.email),
    ];

    return Scaffold(
      backgroundColor: kBg,
      body: pages[_idx],
      bottomNavigationBar: Container(
        color: const Color(0xFF0A2E3B),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _nav(0, Icons.home, 'Home'),
            _nav(1, Icons.search, 'Search'),
            _nav(2, Icons.grid_view, 'Category'),
            _nav(3, Icons.download, 'Download'),
            _nav(4, Icons.person, 'Profile'),
          ],
        ),
      ),
    );
  }

  Widget _nav(int i, IconData ic, String lb) {
    final bool sel = _idx == i;
    return GestureDetector(
      onTap: () => setState(() => _idx = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? kCard : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ic, color: sel ? kYellow : Colors.white54, size: 22),
            Text(
              lb,
              style: TextStyle(
                color: sel ? kYellow : Colors.white54,
                fontSize: 10,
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
  List<MapEntry<String, Map<String, dynamic>>> _movies = [];
  int _bannerIdx = 0;
  final PageController _pageCtrl = PageController();

  @override
  void initState() {
    super.initState();
    try {
      FirebaseDatabase.instance.ref('movies').onValue.listen((event) {
        final rawMap = _asStringMap(event.snapshot.value);
        if (rawMap != null && mounted) {
          final parsed = <MapEntry<String, Map<String, dynamic>>>[];
          for (final entry in rawMap.entries) {
            final item = _asStringMap(entry.value);
            if (item != null) {
              parsed.add(MapEntry(entry.key, item));
            }
          }
          setState(() => _movies = parsed);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bannerList = _movies.length > 7 ? _movies.sublist(0, 7) : _movies;
    final seriesList = _movies
        .where((e) => (e.value['type'] ?? 'movie').toString() == 'series')
        .toList();
    final trendingList = _movies.reversed.toList();
    final animationList = _movies
        .where(
          (e) => (e.value['genre'] ?? '')
              .toString()
              .toLowerCase()
              .contains('animation'),
        )
        .toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchCatPage()),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: kGlass,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.search, color: Colors.white70, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Search movies, VJs, genres...',
                                style: TextStyle(
                                  color: Colors.white54,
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
                const SizedBox(width: 10),
                _iconBtn(Icons.notifications_none),
                const SizedBox(width: 8),
                _iconBtn(Icons.download_outlined),
              ],
            ),
          ),
          Expanded(
            child: _movies.isEmpty
                ? const Center(child: IPhoneLoader())
                : ListView(
                    children: [
                      SizedBox(
                        height: 380,
                        child: PageView.builder(
                          controller: _pageCtrl,
                          itemCount: bannerList.length,
                          onPageChanged: (i) => setState(() => _bannerIdx = i),
                          itemBuilder: (c, i) {
                            final m = bannerList[i].value;
                            final poster = (m['posterUrl'] ?? '').toString();
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: kCard,
                                image: poster.isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(poster),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      kBg.withValues(alpha: 0.95),
                                    ],
                                  ),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: kYellow.withValues(alpha: 0.25),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            (m['vj'] ?? 'VJ JUNIOR').toString(),
                                            style: const TextStyle(
                                              color: kYellow,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _miniTag('HD'),
                                        const SizedBox(width: 6),
                                        _miniTag((m['year'] ?? '2026').toString()),
                                        const SizedBox(width: 6),
                                        Text(
                                          (m['genre'] ?? 'Action').toString(),
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      (m['title'] ?? '').toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      (m['description'] ?? 'Latest VJ translated...')
                                          .toString(),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => PlayerPage(
                                                movie: m,
                                                id: bannerList[i].key,
                                              ),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.play_arrow,
                                            color: kBg,
                                          ),
                                          label: const Text(
                                            'Watch Now',
                                            style: TextStyle(
                                              color: kBg,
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
                                        const SizedBox(width: 8),
                                        IconButton(
                                          onPressed: () async {
                                            final p =
                                                await SharedPreferences.getInstance();
                                            final favs =
                                                p.getStringList('favs') ?? [];
                                            if (favs.contains(bannerList[i].key)) {
                                              favs.remove(bannerList[i].key);
                                            } else {
                                              favs.add(bannerList[i].key);
                                            }
                                            await p.setStringList('favs', favs);
                                          },
                                          icon: const Icon(
                                            Icons.favorite_border,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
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
                          bannerList.length,
                          (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _bannerIdx == i ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _bannerIdx == i ? kYellow : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      _section('Latest Release', _movies),
                      _section('Latest Series', seriesList),
                      _section('Trending Movies', trendingList),
                      _section('Animations', animationList),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData ic) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(ic, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _miniTag(String t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        t,
        style: const TextStyle(color: Colors.white70, fontSize: 9),
      ),
    );
  }

  Widget _section(
    String title,
    List<MapEntry<String, Map<String, dynamic>>> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeeMorePage(title: title, items: items),
                  ),
                ),
                child: const Text(
                  'See More',
                  style: TextStyle(color: kYellow, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 170,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: items.length,
            itemBuilder: (c, i) {
              final m = items[i].value;
              final poster = (m['posterUrl'] ?? '').toString();
              return GestureDetector(
                onTap: () => Navigator.push(
                  c,
                  MaterialPageRoute(
                    builder: (_) => PlayerPage(movie: m, id: items[i].key),
                  ),
                ),
                child: Container(
                  width: 110,
                  margin: const EdgeInsets.only(right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                poster,
                                width: 110,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(
                                  width: 110,
                                  color: kCard,
                                  child: const Icon(
                                    Icons.movie,
                                    color: Colors.white24,
                                  ),
                                ),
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
                                  (m['vj'] ?? 'VJ JUNIOR').toString(),
                                  style: const TextStyle(
                                    color: kBg,
                                    fontSize: 7,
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

class SearchCatPage extends StatefulWidget {
  const SearchCatPage({super.key});

  @override
  State<SearchCatPage> createState() => _SearchCatPageState();
}

class _SearchCatPageState extends State<SearchCatPage> {
  List<String> _vjs = [];
  List<String> _genres = [];
  String _query = '';
  List<MapEntry<String, Map<String, dynamic>>> _results = [];

  @override
  void initState() {
    super.initState();
    try {
      FirebaseDatabase.instance.ref('vjs').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          setState(() {
            _vjs = raw.values
                .map((v) => _asStringMap(v)?['name']?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
          });
        }
      });
      FirebaseDatabase.instance.ref('genres').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          setState(() {
            _genres = raw.values
                .map((v) => _asStringMap(v)?['name']?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
          });
        }
      });
      FirebaseDatabase.instance.ref('movies').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          final parsed = <MapEntry<String, Map<String, dynamic>>>[];
          for (final entry in raw.entries) {
            final item = _asStringMap(entry.value);
            if (item != null) parsed.add(MapEntry(entry.key, item));
          }
          setState(() => _results = parsed);
        }
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? <MapEntry<String, Map<String, dynamic>>>[]
        : _results.where((e) {
            final m = e.value;
            final q = _query.toLowerCase();
            return (m['title'] ?? '').toString().toLowerCase().contains(q) ||
                (m['vj'] ?? '').toString().toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          onChanged: (v) => setState(() => _query = v),
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search movies, VJs, genres...',
            hintStyle: TextStyle(color: Colors.white54),
            border: InputBorder.none,
          ),
        ),
      ),
      body: _query.isNotEmpty
          ? (filtered.isEmpty
                ? const Center(child: IPhoneLoader())
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 0.65,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (c, i) {
                      final m = filtered[i].value;
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          c,
                          MaterialPageRoute(
                            builder: (_) =>
                                PlayerPage(movie: m, id: filtered[i].key),
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  (m['posterUrl'] ?? '').toString(),
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) =>
                                      Container(color: kCard),
                                ),
                              ),
                            ),
                            Text(
                              (m['title'] ?? '').toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                              ),
                              maxLines: 1,
                            ),
                          ],
                        ),
                      );
                    },
                  ))
          : DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    indicatorColor: kYellow,
                    labelColor: kYellow,
                    unselectedLabelColor: Colors.white54,
                    tabs: [
                      Tab(text: 'VJ CATEGORY'),
                      Tab(text: 'GENRE'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _vjs.isEmpty
                            ? const Center(child: IPhoneLoader())
                            : GridView.builder(
                                padding: const EdgeInsets.all(1),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 2.5,
                                    ),
                                itemCount: _vjs.length,
                                itemBuilder: (c, i) => GestureDetector(
                                  onTap: () => Navigator.push(
                                    c,
                                    MaterialPageRoute(
                                      builder: (_) => FilteredPage(
                                        filter: _vjs[i],
                                        type: 'vj',
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: kBg,
                                      border: Border.all(
                                        color: Colors.white10,
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _vjs[i],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        _genres.isEmpty
                            ? const Center(child: IPhoneLoader())
                            : GridView.builder(
                                padding: const EdgeInsets.all(1),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 2.5,
                                    ),
                                itemCount: _genres.length,
                                itemBuilder: (c, i) => GestureDetector(
                                  onTap: () => Navigator.push(
                                    c,
                                    MaterialPageRoute(
                                      builder: (_) => FilteredPage(
                                        filter: _genres[i],
                                        type: 'genre',
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: kBg,
                                      border: Border.all(
                                        color: Colors.white10,
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _genres[i],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class CategoryGridPage extends StatefulWidget {
  const CategoryGridPage({super.key});

  @override
  State<CategoryGridPage> createState() => _CategoryGridPageState();
}

class _CategoryGridPageState extends State<CategoryGridPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  List<String> _vjs = [];
  List<String> _genres = [];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    try {
      FirebaseDatabase.instance.ref('vjs').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          setState(() {
            _vjs = raw.values
                .map((v) => _asStringMap(v)?['name']?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
          });
        }
      });
      FirebaseDatabase.instance.ref('genres').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          setState(() {
            _genres = raw.values
                .map((v) => _asStringMap(v)?['name']?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
          });
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          TabBar(
            controller: _tab,
            indicatorColor: kYellow,
            labelColor: kYellow,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'VJ CATEGORY'),
              Tab(text: 'GENRE'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _vjs.isEmpty
                    ? const Center(child: IPhoneLoader())
                    : GridView.builder(
                        padding: const EdgeInsets.all(1),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2.5,
                            ),
                        itemCount: _vjs.length,
                        itemBuilder: (c, i) => GestureDetector(
                          onTap: () => Navigator.push(
                            c,
                            MaterialPageRoute(
                              builder: (_) =>
                                  FilteredPage(filter: _vjs[i], type: 'vj'),
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: kBg,
                              border: Border.all(
                                color: Colors.white10,
                                width: 0.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _vjs[i],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                _genres.isEmpty
                    ? const Center(child: IPhoneLoader())
                    : GridView.builder(
                        padding: const EdgeInsets.all(1),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2.5,
                            ),
                        itemCount: _genres.length,
                        itemBuilder: (c, i) => GestureDetector(
                          onTap: () => Navigator.push(
                            c,
                            MaterialPageRoute(
                              builder: (_) =>
                                  FilteredPage(filter: _genres[i], type: 'genre'),
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: kBg,
                              border: Border.all(
                                color: Colors.white10,
                                width: 0.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _genres[i],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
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

class FilteredPage extends StatefulWidget {
  final String filter;
  final String type;

  const FilteredPage({super.key, required this.filter, required this.type});

  @override
  State<FilteredPage> createState() => _FilteredPageState();
}

class _FilteredPageState extends State<FilteredPage> {
  List<MapEntry<String, Map<String, dynamic>>> _items = [];

  @override
  void initState() {
    super.initState();
    try {
      FirebaseDatabase.instance.ref('movies').onValue.listen((e) {
        final raw = _asStringMap(e.snapshot.value);
        if (raw != null && mounted) {
          final filtered = <MapEntry<String, Map<String, dynamic>>>[];
          for (final entry in raw.entries) {
            final m = _asStringMap(entry.value);
            if (m == null) continue;
            final matches = widget.type == 'vj'
                ? m['vj'] == widget.filter
                : m['genre'] == widget.filter;
            if (matches) filtered.add(MapEntry(entry.key, m));
          }
          setState(() => _items = filtered);
        }
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        title: Text(widget.filter, style: const TextStyle(color: Colors.white)),
      ),
      body: _items.isEmpty
          ? const Center(child: IPhoneLoader())
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.65,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _items.length,
              itemBuilder: (c, i) {
                final m = _items[i].value;
                return GestureDetector(
                  onTap: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                      builder: (_) => PlayerPage(movie: m, id: _items[i].key),
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            (m['posterUrl'] ?? '').toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(color: kCard),
                          ),
                        ),
                      ),
                      Text(
                        (m['title'] ?? '').toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class SeeMorePage extends StatelessWidget {
  final String title;
  final List<MapEntry<String, Map<String, dynamic>>> items;

  const SeeMorePage({super.key, required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.65,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: items.length,
        itemBuilder: (c, i) {
          final m = items[i].value;
          return GestureDetector(
            onTap: () => Navigator.push(
              c,
              MaterialPageRoute(
                builder: (_) => PlayerPage(movie: m, id: items[i].key),
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          (m['posterUrl'] ?? '').toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(color: kCard),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: kYellow,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            (m['vj'] ?? '').toString(),
                            style: const TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.bold,
                              color: kBg,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  (m['title'] ?? '').toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 9),
                  maxLines: 1,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class DownloadPage extends StatelessWidget {
  const DownloadPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const Text(
                  'Download Manager',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.storage, color: kYellow, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Device Storage',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                    Text(
                      '36.4 GB of 54.3 GB used',
                      style: TextStyle(color: Colors.white54, fontSize: 9),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    value: 0.7,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(kYellow),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Downloads in Progress',
                    style: TextStyle(
                      color: kYellow,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Completed Downloads',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'No Downloads Yet',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminPagePro extends StatelessWidget {
  const AdminPagePro({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        title: const Text(
          'Admin Dashboard Pro',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Movie & Series upload controls coming soon.',
            style: TextStyle(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  final bool isAdmin;
  final String email;

  const ProfilePage({super.key, required this.isAdmin, required this.email});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: kYellow, width: 2),
                  color: kCard,
                ),
                child: const Icon(Icons.person, color: kYellow, size: 30),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAdmin ? 'ADMIN' : 'UG MODZ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    email,
                    style: const TextStyle(color: kYellow, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isAdmin)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text(
                  'Admin Dashboard Pro - Upload Movies/Series',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kYellow,
                  foregroundColor: kBg,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPagePro()),
                ),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                try {
                  final p = await SharedPreferences.getInstance();
                  await p.clear();
                  await FirebaseAuth.instance.signOut();
                } catch (_) {}
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const Splash()),
                  (r) => false,
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  final Map<String, dynamic> movie;
  final String id;

  const PlayerPage({super.key, required this.movie, required this.id});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? _ctrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    final rawUrl = (widget.movie['videoUrl'] ?? '').toString().trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || !uri.hasScheme) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final controller = VideoPlayerController.networkUrl(uri);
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
    final title = (widget.movie['title'] ?? '').toString();
    final videoUrl = (widget.movie['videoUrl'] ?? '').toString();
    final vj = (widget.movie['vj'] ?? 'VJ').toString();
    final genre = (widget.movie['genre'] ?? 'Movie').toString();
    final year = (widget.movie['year'] ?? '2026').toString();
    final casts = (widget.movie['casts'] ?? '').toString();
    final description = (widget.movie['description'] ?? '').toString();

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () {
              if (videoUrl.isNotEmpty) {
                Share.share(videoUrl);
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
                ? const Center(child: IPhoneLoader(size: 32))
                : (_ctrl != null && _ctrl!.value.isInitialized
                      ? VideoPlayer(_ctrl!)
                      : Container(
                          color: Colors.black,
                          child: const Center(
                            child: Icon(
                              Icons.videocam_off,
                              color: Colors.white24,
                              size: 40,
                            ),
                          ),
                        )),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kYellow,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        vj,
                        style: const TextStyle(
                          color: kBg,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$genre • $year • $casts',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.download, color: kBg),
                    label: const Text(
                      'DOWNLOAD',
                      style: TextStyle(
                        color: kBg,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(backgroundColor: kYellow),
                    onPressed: () async {
                      try {
                        await Permission.storage.request();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Download started...')),
                        );
                      } catch (_) {}
                    },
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
