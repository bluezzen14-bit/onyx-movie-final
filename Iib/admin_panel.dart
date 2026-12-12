import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'main.dart';

class OnyxAdminPanel extends StatefulWidget {
  const OnyxAdminPanel({super.key});

  @override
  State<OnyxAdminPanel> createState() => _OnyxAdminPanelState();
}

class _OnyxAdminPanelState extends State<OnyxAdminPanel> {
  int _selectedSection = 0; // 0: Publish Content, 1: Catalog & VJs
  bool _isSaving = false;

  final _titleCtrl = TextEditingController();
  final _vjCtrl = TextEditingController(text: 'VJ JUNIOR');
  final _genreCtrl = TextEditingController(text: 'Action, Thriller');
  final _yearCtrl = TextEditingController(text: '2026');
  final _posterUrlCtrl = TextEditingController(
    text: 'https://picsum.photos/seed/onyxnew/400/600',
  );
  final _streamUrlCtrl = TextEditingController();

  String _selectedType = 'Movie';
  String _selectedRegion = 'Ugandan';

  final List> _recentUploads = [
    {
      'title': 'Psychokinesis',
      'vj': 'VJ JUNIOR',
      'type': 'Movie',
      'region': 'Korean',
    },
    {
      'title': 'Drishyam 3',
      'vj': 'VJ ULIO',
      'type': 'Movie',
      'region': 'Indian',
    },
    {
      'title': 'Shadow Protocol',
      'vj': 'VJ SHAO KHAN',
      'type': 'Series',
      'region': 'Chinese',
    },
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _vjCtrl.dispose();
    _genreCtrl.dispose();
    _yearCtrl.dispose();
    _posterUrlCtrl.dispose();
    _streamUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _publishItem() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a movie or series title first.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final entry = {
      'title': title,
      'vj': _vjCtrl.text.trim().isEmpty ? 'VJ JUNIOR' : _vjCtrl.text.trim(),
      'genre': _genreCtrl.text.trim().isEmpty ? 'Action' : _genreCtrl.text.trim(),
      'year': _yearCtrl.text.trim().isEmpty ? '2026' : _yearCtrl.text.trim(),
      'type': _selectedType,
      'region': _selectedRegion,
      'posterUrl': _posterUrlCtrl.text.trim(),
      'streamUrl': _streamUrlCtrl.text.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };

    try {
      final ref = FirebaseDatabase.instance.ref('onyx_movies/catalog').push();
      await ref.set(entry);
    } catch (_) {
      // Keeps local state updated if Firebase isn't connected in preview
    }

    if (!mounted) return;
    setState(() {
      _recentUploads.insert(0, {
        'title': entry['title']!,
        'vj': entry['vj']!,
        'type': entry['type']!,
        'region': entry['region']!,
      });
      _isSaving = false;
      _titleCtrl.clear();
      _streamUrlCtrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0284C7),
        content: Text('Published "${entry['title']}" (${entry['vj']})'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            SafeArea(
              child: Column(
                children: [
                  // Frosted Glass Top Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: SkyGlassBox(
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      blur: 16,
                      opacity: 0.16,
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'ONYX ADMIN PRO',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0EA5E9).withOpacity(0.28),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF7DD3FC).withOpacity(0.45),
                              ),
                            ),
                            child: const Text(
                              'SKY GLASS',
                              style: TextStyle(
                                color: Color(0xFF7DD3FC),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Section Switcher Tabs
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        _buildSegmentTab('Publish Title', 0),
                        const SizedBox(width: 10),
                        _buildSegmentTab('Recent Titles', 1),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _selectedSection == 0
                        ? _buildPublishForm()
                        : _buildRecentList(),
                  ),
                ],
              ),
            ),
            if (_isSaving)
              const IPhoneLoadingOverlay(message: 'Syncing to Onyx...'),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentTab(String label, int index) {
    final active = _selectedSection == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedSection = index),
        child: SkyGlassBox(
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(vertical: 11),
          opacity: active ? 0.28 : 0.10,
          borderColor: active
              ? const Color(0xFF38BDF8)
              : const Color(0xFF7DD3FC).withOpacity(0.2),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active ? const Color(0xFF7DD3FC) : const Color(0xFFBAE6FD),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPublishForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      child: SkyGlassBox(
        borderRadius: 18,
        padding: const EdgeInsets.all(16),
        opacity: 0.15,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Movie or Series',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            _glassField(_titleCtrl, 'Title (e.g. Violent Night 2)'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _glassField(_vjCtrl, 'VJ Name (e.g. VJ JUNIOR)')),
                const SizedBox(width: 10),
                Expanded(child: _glassField(_yearCtrl, 'Year (2026)')),
              ],
            ),
            const SizedBox(height: 12),
            _glassField(_genreCtrl, 'Genres (Action, Thriller, Comedy)'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _glassDropdown(
                    value: _selectedType,
                    items: const ['Movie', 'Series'],
                    onChanged: (v) => setState(() => _selectedType = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _glassDropdown(
                    value: _selectedRegion,
                    items: const [
                      'Ugandan',
                      'Indian',
                      'Korean',
                      'Chinese',
                      'Hollywood',
                      'Nigerian',
                    ],
                    onChanged: (v) => setState(() => _selectedRegion = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _glassField(_posterUrlCtrl, 'Poster Image URL'),
            const SizedBox(height: 12),
            _glassField(_streamUrlCtrl, 'Video Stream / MP4 URL'),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0EA5E9),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _publishItem,
                icon: const Icon(Icons.cloud_upload_rounded),
                label: const Text(
                  'PUBLISH TO ONYX MOVIES',
                  style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 13.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
        filled: true,
        fillColor: const Color(0xFF041428).withOpacity(0.55),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color(0xFF7DD3FC).withOpacity(0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF38BDF8), width: 1.4),
        ),
      ),
    );
  }

  Widget _glassDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF041428).withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7DD3FC).withOpacity(0.25)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF07223E),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildRecentList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: _recentUploads.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final item = _recentUploads[i];
        return SkyGlassBox(
          borderRadius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          opacity: 0.14,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item['vj'] ?? 'VJ',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    Text(
                      '${item['type']} • ${item['region']}',
                      style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle_rounded, color: Color(0xFF38BDF8), size: 20),
            ],
          ),
        );
      },
    );
  }
}
