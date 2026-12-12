import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'main.dart';
import 'user_panel.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _titleCtrl = TextEditingController();
  final _vjCtrl = TextEditingController(text: 'VJ JUNIOR');
  final _seasonCtrl = TextEditingController(text: 'Season 1');
  final _yearCtrl = TextEditingController(text: '2026');
  final _castsCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _newCatCtrl = TextEditingController();

  String _uploadType = 'movie'; // 'movie' or 'series'
  String _selectedGenre = 'Action';
  String _selectedSection = 'Latest Release';

  File? _posterFile;
  File? _videoFile;
  bool _uploading = false;
  double _uploadProgress = 0.0;
  String _uploadStatus = '';

  List<MapEntry<String, String>> _vjs = [];
  List<MapEntry<String, String>> _genres = [];
  int _movieCount = 0;
  int _seriesCount = 0;

  final List<String> _userSections = [
    'Latest Release',
    'Latest Series',
    'Trending Movies',
    'Animations',
    'Indian Movies',
  ];

  @override
  void initState() {
    super.initState();
    _listenDatabase();
  }

  void _listenDatabase() {
    FirebaseDatabase.instance.ref('vjs').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        setState(() {
          _vjs = raw.entries
              .map((entry) => MapEntry(
                    entry.key,
                    asMap(entry.value)?['name']?.toString() ?? '',
                  ))
              .where((entry) => entry.value.isNotEmpty)
              .toList();
        });
      }
    });

    FirebaseDatabase.instance.ref('genres').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        setState(() {
          _genres = raw.entries
              .map((entry) => MapEntry(
                    entry.key,
                    asMap(entry.value)?['name']?.toString() ?? '',
                  ))
              .where((entry) => entry.value.isNotEmpty)
              .toList();
          if (_genres.isNotEmpty &&
              !_genres.any((g) => g.value == _selectedGenre)) {
            _selectedGenre = _genres.first.value;
          }
        });
      }
    });

    FirebaseDatabase.instance.ref('movies').onValue.listen((e) {
      final raw = asMap(e.snapshot.value);
      if (raw != null && mounted) {
        int m = 0, s = 0;
        for (final val in raw.values) {
          final item = asMap(val);
          if (item?['type'] == 'series') {
            s++;
          } else {
            m++;
          }
        }
        setState(() {
          _movieCount = m;
          _seriesCount = s;
        });
      }
    });
  }

  Future<void> _pickPoster() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null && mounted) {
      setState(() => _posterFile = File(picked.path));
    }
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result != null && result.files.single.path != null && mounted) {
      setState(() => _videoFile = File(result.files.single.path!));
    }
  }

  Future<void> _addTag(String node) async {
    final name = _newCatCtrl.text.trim();
    if (name.isEmpty) return;
    await FirebaseDatabase.instance.ref(node).push().set({'name': name});
    _newCatCtrl.clear();
  }

  Future<void> _removeTag(String node, String key) async {
    await FirebaseDatabase.instance.ref('$node/$key').remove();
  }

  Future<void> _uploadContent() async {
    if (_titleCtrl.text.trim().isEmpty ||
        _posterFile == null ||
        _videoFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter title and pick both poster & video'),
        ),
      );
      return;
    }

    setState(() {
      _uploading = true;
      _uploadProgress = 0;
      _uploadStatus = 'Uploading poster...';
    });

    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storage = FirebaseStorage.instance;

      // 1. Upload Poster
      final posterRef = storage.ref('posters/$ts.jpg');
      await posterRef.putFile(_posterFile!);
      final posterUrl = await posterRef.getDownloadURL();

      // 2. Upload Large Video File with Live Progress
      setState(() => _uploadStatus = 'Uploading video file...');
      final videoRef = storage.ref('videos/$ts.mp4');
      final uploadTask = videoRef.putFile(_videoFile!);

      uploadTask.snapshotEvents.listen((snap) {
        if (snap.totalBytes > 0 && mounted) {
          setState(() {
            _uploadProgress = snap.bytesTransferred / snap.totalBytes;
          });
        }
      });

      await uploadTask;
      final videoUrl = await videoRef.getDownloadURL();

      // 3. Save Metadata to Realtime Database -> Appears immediately in User Panel
      setState(() => _uploadStatus = 'Publishing to User Panel...');
      final vjName = _vjCtrl.text.trim().isEmpty
          ? 'VJ JUNIOR'
          : _vjCtrl.text.trim().toUpperCase();

      await FirebaseDatabase.instance.ref('movies').push().set({
        'title': _titleCtrl.text.trim(),
        'type': _uploadType,
        'vj': vjName,
        'season': _uploadType == 'series' ? _seasonCtrl.text.trim() : '',
        'genre': _selectedGenre,
        'section': _selectedSection,
        'year': _yearCtrl.text.trim(),
        'casts': _castsCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'posterUrl': posterUrl,
        'videoUrl': videoUrl,
        'createdAt': ts,
      });

      // Ensure VJ exists in vjs list
      if (!_vjs.any((v) => v.value.toUpperCase() == vjName)) {
        await FirebaseDatabase.instance.ref('vjs').push().set({'name': vjName});
      }

      if (!mounted) return;
      setState(() {
        _uploading = false;
        _posterFile = null;
        _videoFile = null;
        _titleCtrl.clear();
        _castsCtrl.clear();
        _descCtrl.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload complete! Now live in the User Panel.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _uploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final genreOptions = _genres.isEmpty
        ? ['Action', 'Animation', 'Indian Movies', 'Comedy', 'Horror', 'Drama']
        : _genres.map((g) => g.value).toList();

    if (!genreOptions.contains(_selectedGenre)) {
      _selectedGenre = genreOptions.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard Pro'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Dashboard Counters
          Row(
            children: [
              _statBox('Movies', '$_movieCount'),
              const SizedBox(width: 10),
              _statBox('Series', '$_seriesCount'),
              const SizedBox(width: 10),
              _statBox('VJs', '${_vjs.length}'),
            ],
          ),
          const SizedBox(height: 18),

          // Add / Remove VJs & Genres
          const Text(
            'MANAGE VJs & GENRES',
            style: TextStyle(color: kYellow, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newCatCtrl,
                  decoration: const InputDecoration(
                    hintText: 'New VJ or Genre name...',
                    filled: true,
                    fillColor: kGlass,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _addTag('genres'),
                style: ElevatedButton.styleFrom(backgroundColor: kYellow),
                child: const Text(
                  '+Genre',
                  style: TextStyle(color: Colors.black),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () => _addTag('vjs'),
                style: ElevatedButton.styleFrom(backgroundColor: kYellow),
                child: const Text('+VJ', style: TextStyle(color: Colors.black)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              ..._genres.map(
                (g) => Chip(
                  label: Text(g.value, style: const TextStyle(fontSize: 11)),
                  onDeleted: () => _removeTag('genres', g.key),
                ),
              ),
              ..._vjs.map(
                (v) => Chip(
                  backgroundColor: kYellow.withValues(alpha: 0.25),
                  label: Text(v.value, style: const TextStyle(fontSize: 11)),
                  onDeleted: () => _removeTag('vjs', v.key),
                ),
              ),
            ],
          ),
          const Divider(height: 28),

          // Upload Movie or Series Form
          const Text(
            'UPLOAD MOVIE OR SERIES FROM DEVICE',
            style: TextStyle(color: kYellow, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'movie', label: Text('Upload Movie')),
              ButtonSegment(value: 'series', label: Text('Upload Series')),
            ],
            selected: {_uploadType},
            onSelectionChanged: (s) => setState(() {
              _uploadType = s.first;
              _selectedSection =
                  _uploadType == 'series' ? 'Latest Series' : 'Latest Release';
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Movie / Series Title',
              filled: true,
              fillColor: kGlass,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _vjCtrl,
            decoration: const InputDecoration(
              labelText: 'VJ Who Translated (e.g. VJ JUNIOR, VJ ICE P)',
              filled: true,
              fillColor: kGlass,
            ),
          ),
          if (_uploadType == 'series') ...[
            const SizedBox(height: 10),
            TextField(
              controller: _seasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Season & Episode (e.g. Season 1 - Ep 1)',
                filled: true,
                fillColor: kGlass,
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _yearCtrl,
            decoration: const InputDecoration(
              labelText: 'Year of Release',
              filled: true,
              fillColor: kGlass,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _castsCtrl,
            decoration: const InputDecoration(
              labelText: 'Casts (Actors)',
              filled: true,
              fillColor: kGlass,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description / Plot',
              filled: true,
              fillColor: kGlass,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedGenre,
            decoration: const InputDecoration(
              labelText: 'Select Category / Genre',
              filled: true,
              fillColor: kGlass,
            ),
            items: genreOptions
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => _selectedGenre = v!),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedSection,
            decoration: const InputDecoration(
              labelText: 'User Panel Section Location',
              filled: true,
              fillColor: kGlass,
            ),
            items: _userSections
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => _selectedSection = v!),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickPoster,
                  icon: const Icon(Icons.image, color: kYellow),
                  label: Text(
                    _posterFile == null ? 'Pick Poster' : 'Poster Ready ✓',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickVideo,
                  icon: const Icon(Icons.video_file, color: kYellow),
                  label: Text(
                    _videoFile == null ? 'Pick Video File' : 'Video Ready ✓',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_uploading) ...[
            LinearProgressIndicator(value: _uploadProgress, color: kYellow),
            const SizedBox(height: 6),
            Text(
              '$_uploadStatus ${(100 * _uploadProgress).toStringAsFixed(0)}%',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _uploading ? null : _uploadContent,
              icon: const Icon(Icons.cloud_upload, color: Colors.black),
              label: const Text(
                'UPLOAD TO USER PANEL',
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
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kGlass,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: kYellow,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
