import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'admin_panel.dart';

class MovieItem {
  final String id;
  final String title;
  final String vj;
  final String genre;
  final String year;
  final String type; // 'Movie' or 'Series'
  final String region;
  final String posterUrl;

  const MovieItem({
    required this.id,
    required this.title,
    required this.vj,
    required this.genre,
    required this.year,
    required this.type,
    required this.region,
    required this.posterUrl,
  });
}

class DownloadTaskItem {
  final String title;
  final String subtitle;
  final String sizeText;
  final double progress;
  bool isPaused;

  DownloadTaskItem({
    required this.title,
    required this.subtitle,
    required this.sizeText,
    required this.progress,
    this.isPaused = true,
  });
}

class OnyxUserPanel extends StatefulWidget {
  const OnyxUserPanel({super.key});

  @override
  State<OnyxUserPanel> createState() => _OnyxUserPanelState();
}

class _OnyxUserPanelState extends State<OnyxUserPanel> {
  int _bottomIndex = 0;
  int _topCategoryIndex = 0; // 0: All, 1: Movies, 2: Series
  int _heroPage = 0;
  int _filterSubTab = 0; // 0: VJ CATEGORY, 1: GENRE, 2: REGIONS
  int _downloadSubTab = 0; // 0: In Progress, 1: Completed, 2: Failed
  bool _isLoading = false;
  bool _saveInGallery = false;
  String? _selectedFilterValue;

  final Set<String> _watchlistIds = {};

  final List<MovieItem> _catalog = const [
    MovieItem(
      id: '1',
      title: 'PSYCHOKINESIS',
      vj: 'VJ JUNIOR',
      genre: 'Action, Comedy, Fantasy',
      year: '2018',
      type: 'Movie',
      region: 'Korean',
      posterUrl: 'https://picsum.photos/seed/onyxhero/600/900',
    ),
    MovieItem(
      id: '2',
      title: 'The Legend of 1900',
      vj: 'VJ ULIO',
      genre: 'Drama, Music',
      year: '2024',
      type: 'Movie',
      region: 'Hollywood',
      posterUrl: 'https://picsum.photos/seed/onyx1/400/600',
    ),
    MovieItem(
      id: '3',
      title: 'Drishyam 3',
      vj: 'VJ ULIO',
      genre: 'Thriller, Crime',
      year: '2026',
      type: 'Movie',
      region: 'Indian',
      posterUrl: 'https://picsum.photos/seed/onyx2/400/600',
    ),
    MovieItem(
      id: '4',
      title: 'Ghost Train',
      vj: 'VJ EMMY',
      genre: 'Horror, Mystery',
      year: '2025',
      type: 'Movie',
      region: 'Korean',
      posterUrl: 'https://picsum.photos/seed/onyx3/400/600',
    ),
    MovieItem(
      id: '5',
      title: 'Midnight Seoul',
      vj: 'VJ IVO',
      genre: 'Drama, Romance',
      year: '2026',
      type: 'Series',
      region: 'Korean',
      posterUrl: 'https://picsum.photos/seed/onyx4/400/600',
    ),
    MovieItem(
      id: '6',
      title: 'Shadow Protocol',
      vj: 'VJ SHAO KHAN',
      genre: 'Action, Thriller',
      year: '2026',
      type: 'Series',
      region: 'Chinese',
      posterUrl: 'https://picsum.photos/seed/onyx5/400/600',
    ),
    MovieItem(
      id: '7',
      title: 'Blooming Crown',
      vj: 'VJ HD',
      genre: 'Romance, Fantasy',
      year: '2025',
      type: 'Series',
      region: 'Korean',
      posterUrl: 'https://picsum.photos/seed/onyx6/400/600',
    ),
  ];

  final List<String> _vjs = const [
    'VJ JUNIOR', 'VJ EMMY', 'VJ ICE P',
    'VJ JULIO', 'VJ JINGO', 'VJ SOUL',
    'VJ ASHIM', 'VJ BANKS', 'VJ BAROS',
    'VJ BONNY', 'VJ CABS', 'VJ CB',
    'VJ DAN DE', 'VJ EDDY', 'VJ FREDY',
    'VJ HAM', 'VJ HD', 'VJ HEAVY K',
    'VJ HENRICO', 'VJ ISMA K', 'VJ ISMA PRO',
    'VJ IVO', 'VJ JIMMY', 'VJ JOVAN',
    'VJ JUMPERS', 'VJ KALI', 'VJ KEVIN',
  ];

  final List<String> _genres = const [
    'ACTION', 'COMEDY', 'DRAMA',
    'HORROR', 'THRILLER', 'ROMANCE',
    'SCI-FI', 'FANTASY', 'ANIMATION',
  ];

  final List<String> _regions = const [
    'HOLLYWOOD', 'INDIAN', 'KOREAN',
    'CHINESE', 'UGANDAN', 'NIGERIAN',
  ];

  final List<DownloadTaskItem> _downloads = [
    DownloadTaskItem(
      title: 'Carrie - Episode 4',
      subtitle: 'Episode 4: DRAMATIC ARTS',
      sizeText: '639.5 KB / 812.1 MB',
      progress: 0.02,
    ),
    DownloadTaskItem(
      title: 'You+Me - Against the World',
      subtitle: 'Full Movie • VJ Junior',
      sizeText: '1.3 MB / 2.1 GB',
      progress: 0.02,
    ),
    DownloadTaskItem(
      title: 'Rise of the Footsoldier: Retribution',
      subtitle: 'Full Movie • VJ Emmy',
      sizeText: '2.2 MB / 1.7 GB',
      progress: 0.02,
    ),
  ];

  Future<void> _triggerIPhoneLoader([String? label]) async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() => _isLoading = false);
  }

  void _toggleWatchlist(MovieItem item) {
    setState(() {
      if (_watchlistIds.contains(item.id)) {
        _watchlistIds.remove(item.id);
      } else {
        _watchlistIds.add(item.id);
      }
    });
  }

  void _openPlayerSheet(MovieItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: SkyGlassBox(
          borderRadius: 24,
          padding: const EdgeInsets.all(20),
          blur: 20,
          opacity: 0.24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.vj,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(item.posterUrl, fit: BoxFit.cover),
                      Container(color: const Color(0xFF031122).withValues(alpha: 0.45)),
                      const Center(
                        child: CupertinoActivityIndicator(
                          radius: 16,
                          color: Color(0xFF7DD3FC),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                item.title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '${item.genre} • ${item.year}',
                style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 13),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0EA5E9),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() {
                          _downloads.insert(
                            0,
                            DownloadTaskItem(
                              title: item.title,
                              subtitle: '${item.type} • ${item.vj}',
                              sizeText: '0.0 MB / 1.4 GB',
                              progress: 0.05,
                              isPaused: false,
                            ),
                          );
                          _bottomIndex = 3;
                        });
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download MP4'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SkyGlassBox(
                    borderRadius: 12,
                    child: IconButton(
                      icon: const Icon(Icons.cast_rounded, color: Color(0xFF7DD3FC)),
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildFilterTab(),
      _buildWatchlistTab(),
      _buildDownloadsTab(),
      _buildAccountTab(),
    ];

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A2E52),
              Color(0xFF061B34),
              Color(0xFF031020),
            ],
          ),
        ),
        child: Stack(
          children: [
            pages[_bottomIndex],
            if (_isLoading)
              const IPhoneLoadingOverlay(message: 'Loading Onyx...'),
          ],
        ),
      ),
      bottomNavigationBar: _buildTransparentBottomNav(),
    );
  }

  Widget _buildTransparentBottomNav() {
    final navItems = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Filter'),
      (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Watchlist'),
      (Icons.download_outlined, Icons.download_rounded, 'Downloads'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
    ];

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.only(top: 8, bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF07223E).withValues(alpha: 0.72),
            border: Border(
              top: BorderSide(
                color: const Color(0xFF7DD3FC).withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(navItems.length, (i) {
              final active = _bottomIndex == i;
              final color = active ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _bottomIndex = i);
                  _triggerIPhoneLoader();
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(active ? navItems[i].$2 : navItems[i].$1, color: color, size: 23),
                    const SizedBox(height: 3),
                    Text(
                      navItems[i].$3,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    final movies = _catalog.where((m) => m.type == 'Movie').toList();
    final series = _catalog.where((m) => m.type == 'Series').toList();
    final heroList = _catalog.take(5).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 92),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 460,
            child: Stack(
              children: [
                PageView.builder(
                  itemCount: heroList.length,
                  onPageChanged: (idx) => setState(() => _heroPage = idx),
                  itemBuilder: (_, idx) {
                    final hero = heroList[idx];
                    final inList = _watchlistIds.contains(hero.id);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(hero.posterUrl, fit: BoxFit.cover),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF061B34).withValues(alpha: 0.55),
                                const Color(0xFF0A2E52).withValues(alpha: 0.18),
                                const Color(0xFF061B34).withValues(alpha: 0.95),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 24,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${hero.genre.split(',').first.toUpperCase()} • NEW RELEASE',
                                style: const TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hero.title.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${hero.genre} • ${hero.year}',
                                style: const TextStyle(
                                  color: Color(0xFFBAE6FD),
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF0EA5E9),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () => _openPlayerSheet(hero),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                                      label: const Text(
                                        'Watch Now',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _toggleWatchlist(hero),
                                      child: SkyGlassBox(
                                        borderRadius: 10,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        opacity: 0.22,
                                        child: Center(
                                          child: Text(
                                            inList ? '✓ In My List' : '+ My List',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: SkyGlassBox(
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      blur: 16,
                      opacity: 0.16,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF38BDF8).withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'OM',
                              style: TextStyle(
                                color: Color(0xFF7DD3FC),
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          ...['All', 'Movies', 'Series'].asMap().entries.map((e) {
                            final selected = _topCategoryIndex == e.key;
                            return GestureDetector(
                              onTap: () => setState(() => _topCategoryIndex = e.key),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      e.value,
                                      style: TextStyle(
                                        color: selected
                                            ? const Color(0xFF38BDF8)
                                            : Colors.white,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      height: 2.5,
                                      width: 22,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? const Color(0xFF38BDF8)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const Spacer(),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: const Icon(Icons.search_rounded, color: Colors.white, size: 22),
                            onPressed: () => _triggerIPhoneLoader('Searching catalog...'),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: const Icon(Icons.notifications_rounded, color: Colors.white, size: 21),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 6,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(heroList.length, (i) {
                      final active = _heroPage == i;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 5,
                        width: active ? 18 : 5,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF38BDF8)
                              : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_topCategoryIndex != 2)
            _buildPosterSection('LATEST MOVIES ON ONYX', movies),
          const SizedBox(height: 16),
          if (_topCategoryIndex != 1)
            _buildPosterSection('LATEST SERIES', series),
        ],
      ),
    );
  }

  Widget _buildPosterSection(String title, List<MovieItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _bottomIndex = 1),
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: Color(0xFF38BDF8),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 205,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => _openPlayerSheet(item),
                child: SizedBox(
                  width: 122,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(item.posterUrl, fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7).withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFF7DD3FC).withValues(alpha: 0.5),
                                    width: 0.6,
                                  ),
                                ),
                                child: Text(
                                  item.vj,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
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

  Widget _buildFilterTab() {
    final tabs = ['VJ CATEGORY', 'GENRE', 'REGIONS'];
    final activeList = _filterSubTab == 0
        ? _vjs
        : _filterSubTab == 1
            ? _genres
            : _regions;

    return SafeArea(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: List.generate(tabs.length, (i) {
                final active = _filterSubTab == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _filterSubTab = i;
                      _selectedFilterValue = null;
                    }),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            tabs[i],
                            style: TextStyle(
                              color: active ? Colors.white : const Color(0xFF94A3B8),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          height: 2.5,
                          color: active ? const Color(0xFF38BDF8) : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 92),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.45,
              ),
              itemCount: activeList.length,
              itemBuilder: (_, idx) {
                final label = activeList[idx];
                final isSelected = _selectedFilterValue == label;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedFilterValue = label);
                    _triggerIPhoneLoader('Filtering $label...');
                  },
                  child: SkyGlassBox(
                    borderRadius: 10,
                    opacity: isSelected ? 0.32 : 0.12,
                    borderColor: isSelected
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF7DD3FC).withValues(alpha: 0.22),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF7DD3FC) : Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchlistTab() {
    final saved = _catalog.where((m) => _watchlistIds.contains(m.id)).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My List',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Expanded(
              child: saved.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SkyGlassBox(
                            borderRadius: 48,
                            padding: const EdgeInsets.all(24),
                            opacity: 0.18,
                            child: const Icon(
                              Icons.bookmark_border_rounded,
                              size: 40,
                              color: Color(0xFF38BDF8),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Your Watchlist is Empty',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Tap '+ My List' on any movie or series to save it for\nlater viewing.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFBAE6FD),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.only(top: 16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.62,
                      ),
                      itemCount: saved.length,
                      itemBuilder: (_, i) {
                        final item = saved[i];
                        return GestureDetector(
                          onTap: () => _openPlayerSheet(item),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(item.posterUrl, fit: BoxFit.cover),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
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
  }

  Widget _buildDownloadsTab() {
    final subTabs = ['Downloads in\nProgress', 'Completed\nDownloads', 'Failed Downloads'];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => setState(() => _bottomIndex = 0),
                ),
                const Text(
                  'Download Manager',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SkyGlassBox(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              opacity: 0.16,
              child: Column(
                children: [
                  Row(
                    children: const [
                      Icon(Icons.storage_rounded, color: Color(0xFF38BDF8), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Device Storage',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      Spacer(),
                      Text(
                        '37.9 GB of 54.3 GB used (16.5 GB free)',
                        style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: const LinearProgressIndicator(
                      value: 0.70,
                      minHeight: 7,
                      backgroundColor: Color(0xFF0C2D4E),
                      valueColor: AlwaysStoppedAnimation(Color(0xFF38BDF8)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(subTabs.length, (i) {
                final active = _downloadSubTab == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _downloadSubTab = i),
                    child: Column(
                      children: [
                        Text(
                          subTabs[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: active ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 2.5,
                          color: active ? const Color(0xFF38BDF8) : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: _downloads.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final d = _downloads[i];
                  return SkyGlassBox(
                    borderRadius: 14,
                    padding: const EdgeInsets.all(12),
                    opacity: 0.15,
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            'https://picsum.photos/seed/dl$i/200/300',
                            width: 74,
                            height: 102,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                d.subtitle,
                                style: const TextStyle(
                                  color: Color(0xFFBAE6FD),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    '${(d.progress * 100).toInt()}%   ${d.sizeText}',
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    d.isPaused ? 'Paused' : 'Downloading',
                                    style: const TextStyle(
                                      color: Color(0xFF7DD3FC),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  GestureDetector(
                                    onTap: () => setState(() => d.isPaused = !d.isPaused),
                                    child: Text(
                                      d.isPaused ? 'RESUME' : 'PAUSE',
                                      style: const TextStyle(
                                        color: Color(0xFF38BDF8),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  GestureDetector(
                                    onTap: () => setState(() => _downloads.removeAt(i)),
                                    child: const Text(
                                      'CANCEL',
                                      style: TextStyle(
                                        color: Color(0xFFF87171),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
  }

  Widget _buildAccountTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 98),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.18),
                    border: Border.all(color: const Color(0xFF38BDF8), width: 2),
                  ),
                  child: const Icon(Icons.person_rounded, size: 38, color: Color(0xFF38BDF8)),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'ONYX MEMBER ★',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'member@onyxmovies.app',
                      style: TextStyle(color: Color(0xFF38BDF8), fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            SkyGlassBox(
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              opacity: 0.18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'VIP Premium',
                        style: TextStyle(
                          color: Color(0xFF38BDF8),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0EA5E9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'ACTIVE VIP',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Enjoy Ultra HD 4K streaming, simultaneous viewing, local offline downloads, and zero advertisements.',
                    style: TextStyle(color: Color(0xFFE0F2FE), fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Status: Active Subscription',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0EA5E9),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _triggerIPhoneLoader('Checking subscription...'),
                      icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                      label: const Text(
                        'UPGRADE SUBSCRIPTION',
                        style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'More Options',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                SkyGlassBox(
                  borderRadius: 14,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(Icons.photo_library_rounded, color: Color(0xFF38BDF8)),
                          CupertinoSwitch(
                            value: _saveInGallery,
                            activeTrackColor: const Color(0xFF0EA5E9),
                            onChanged: (v) => setState(() => _saveInGallery = v),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Save in Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Text('Internal App', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5)),
                        ],
                      ),
                    ],
                  ),
                ),
                _buildOptionCard(Icons.star_rounded, 'Rate Us', 'Rate on Play Store'),
                _buildOptionCard(Icons.support_agent_rounded, 'Contact Us', 'Customer Support'),
                _buildOptionCard(Icons.share_rounded, 'Share App', 'Invite Friends'),
                _buildOptionCard(Icons.privacy_tip_rounded, 'Privacy Policy', 'Terms & Policy'),
                _buildOptionCard(Icons.lock_rounded, 'Update Password', 'Account Security'),
              ],
            ),
            const SizedBox(height: 12),
            _buildWideActionTile(
              icon: Icons.admin_panel_settings_rounded,
              title: 'Admin Dashboard',
              subtitle: 'Publish movies, series & VJ badges',
              titleColor: const Color(0xFF38BDF8),
              showArrow: true,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnyxAdminPanel()),
                );
              },
            ),
            const SizedBox(height: 10),
            _buildWideActionTile(
              icon: Icons.delete_outline_rounded,
              title: 'Delete Account',
              subtitle: 'Permanently remove your account',
              titleColor: const Color(0xFFF87171),
            ),
            const SizedBox(height: 10),
            _buildWideActionTile(
              icon: Icons.logout_rounded,
              title: 'Log Out',
              subtitle: 'Sign out of your Onyx Movies account',
              showArrow: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(IconData icon, String title, String subtitle) {
    return SkyGlassBox(
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF38BDF8), size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWideActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Color titleColor = Colors.white,
    bool showArrow = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SkyGlassBox(
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: titleColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                  ),
                ],
              ),
            ),
            if (showArrow)
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}
