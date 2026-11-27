import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:local_auth/local_auth.dart';

const Color kBlue = Color(0xFF0A84FF);
const Color kBg = Color(0xFF081B4D);
const storage = FlutterSecureStorage();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); } catch(e){}
  try { await FirebaseMessaging.instance.requestPermission(); } catch(e){}
  runApp(const OnyxApp());
}

class OnyxApp extends StatelessWidget {
  const OnyxApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: kBg),
      home: const SplashScreen(),
    );
  }
}

class IPhoneLoader extends StatefulWidget {
  const IPhoneLoader({super.key});
  @override
  State<IPhoneLoader> createState() => _IPhoneLoaderState();
}
class _IPhoneLoaderState extends State<IPhoneLoader> with SingleTickerProviderStateMixin {
  late AnimationController ctrl;
  @override
  void initState() {
    super.initState();
    ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }
  @override
  void dispose() { ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: ctrl,
      child: const Icon(Icons.refresh_rounded, color: kBlue, size: 32),
    );
  }
}

class SafePoster extends StatelessWidget {
  final String base64Str;
  final String vjCorner;
  const SafePoster({super.key, required this.base64Str, this.vjCorner=''});
  @override
  Widget build(BuildContext context) {
    Widget img;
    try {
      if(base64Str.isEmpty) throw 'empty';
      final b = base64Decode(base64Str);
      img = Image.memory(b, fit: BoxFit.cover);
    } catch(e) {
      img = Container(color: const Color(0xFF1E293B), child: const Center(child: Icon(Icons.movie, color: Colors.white24, size: 40)));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          img,
          if(vjCorner.isNotEmpty)
            Positioned(
              top: 4, right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal:5, vertical:2),
                decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(6)),
                child: Text(vjCorner, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() { super.initState(); check(); }
  check() async {
    await Future.delayed(const Duration(seconds:2));
    final p = await SharedPreferences.getInstance();
    final logged = p.getBool('logged')??false;
    final email = p.getString('email')??'';
    final isAdmin = p.getBool('isAdmin')??false;
    if(!mounted) return;
    if(logged) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> PasscodeScreen(email: email, isAdmin: isAdmin)));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> LoginScreen(onTheme: (){})));
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.play_circle_fill, color: kBlue, size: 80),
            SizedBox(height:12),
            Text('ONYX MOVIES', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            Text('BLUE EDITION', style: TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 2)),
            SizedBox(height:20),
            IPhoneLoader(),
          ],
        ),
      ),
    );
  }
}

class PasscodeScreen extends StatefulWidget {
  final String email; final bool isAdmin;
  const PasscodeScreen({super.key, required this.email, required this.isAdmin});
  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}
class _PasscodeScreenState extends State<PasscodeScreen> {
  String code = '';
  @override
  void initState() { super.initState(); checkBio(); }
  checkBio() async {
    final auth = LocalAuthentication();
    try {
      final can = await auth.canCheckBiometrics;
      if(can) {
        final did = await auth.authenticate(localizedReason: 'Unlock ONYX');
        if(did && mounted) goHome();
      }
    } catch(e){}
  }
  goHome() { Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: widget.email, isAdmin: widget.isAdmin))); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock, color: kBlue, size: 60),
            const SizedBox(height:12),
            const Text('Enter Passcode', style: TextStyle(color: Colors.white)),
            const SizedBox(height:12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (i)=> Container(margin: const EdgeInsets.all(6), width:14, height:14, decoration: BoxDecoration(shape: BoxShape.circle, color: i<code.length ? kBlue : Colors.white24))),
            ),
            const SizedBox(height:20),
            Wrap(
              spacing:12, runSpacing:12, alignment: WrapAlignment.center,
              children: List.generate(10, (i){
                final n = i==9 ? 0 : i+1;
                return GestureDetector(
                  onTap: () async {
                    if(code.length<6) {
                      setState(()=> code += n.toString());
                      if(code.length==6) {
                        final saved = await storage.read(key: 'passcode');
                        if(saved==null) {
                          await storage.write(key: 'passcode', value: code);
                          goHome();
                        } else if(saved==code) {
                          goHome();
                        } else {
                          setState(()=> code='');
                          if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Wrong code')));
                        }
                      }
                    }
                  },
                  child: Container(width:70, height:70, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1E293B)), child: Center(child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 22)))),
                );
              }),
            ),
            TextButton(onPressed: () async { final auth=LocalAuthentication(); try{ final did=await auth.authenticate(localizedReason:'Biometric'); if(did) goHome(); }catch(e){} }, child: const Text('Use Fingerprint', style: TextStyle(color: kBlue))),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final VoidCallback onTheme;
  const LoginScreen({super.key, required this.onTheme});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final emailC = TextEditingController();
  final passC = TextEditingController();
  bool loading = false;
  String err = '';
  login() async {
    setState(()=> loading=true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: emailC.text.trim(), password: passC.text.trim());
      final email = cred.user!.email??'';
      final isAdmin = email.toLowerCase()=='mugabibenjamin14@gmail.com' || email.toLowerCase()=='rachetyaz900@gmail.com';
      final p = await SharedPreferences.getInstance();
      await p.setBool('logged', true);
      await p.setString('email', email);
      await p.setBool('isAdmin', isAdmin);
      if(!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: email, isAdmin: isAdmin)));
    } catch(e) { setState(()=> err=e.toString()); }
    setState(()=> loading=false);
  }
  googleLogin() async {
    try {
      final gUser = await GoogleSignIn().signIn();
      if(gUser==null) return;
      final gAuth = await gUser.authentication;
      final cred = GoogleAuthProvider.credential(accessToken: gAuth.accessToken, idToken: gAuth.idToken);
      final res = await FirebaseAuth.instance.signInWithCredential(cred);
      final email = res.user!.email??'';
      final isAdmin = email.toLowerCase()=='mugabibenjamin14@gmail.com';
      final p = await SharedPreferences.getInstance();
      await p.setBool('logged', true);
      await p.setString('email', email);
      await p.setBool('isAdmin', isAdmin);
      if(!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: email, isAdmin: isAdmin)));
    } catch(e) { setState(()=> err=e.toString()); }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('Login', style: TextStyle(color: Colors.white))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.play_circle_fill, color: kBlue, size: 70),
            const SizedBox(height:20),
            TextField(controller: emailC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:12),
            TextField(controller: passC, obscureText: true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            if(err.isNotEmpty) Padding(padding: const EdgeInsets.only(top:10), child: Text(err, style: const TextStyle(color: Colors.red))),
            const SizedBox(height:20),
            SizedBox(width: double.infinity, height:50, child: ElevatedButton(onPressed: loading ? null : login, style: ElevatedButton.styleFrom(backgroundColor: kBlue), child: loading ? const IPhoneLoader() : const Text('LOGIN', style: TextStyle(color: Colors.white)))),
            const SizedBox(height:12),
            SizedBox(width: double.infinity, height:50, child: ElevatedButton.icon(onPressed: googleLogin, icon: const Icon(Icons.login, color: Colors.white), label: const Text('Google Sign-In', style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B)))),
            TextButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> RegisterScreen(onTheme: widget.onTheme))), child: const Text('Create Account', style: TextStyle(color: kBlue))),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  final VoidCallback onTheme;
  const RegisterScreen({super.key, required this.onTheme});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends State<RegisterScreen> {
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  bool loading = false;
  String err = '';
  register() async {
    if(passC.text != confirmC.text) { setState(()=> err='Passwords not match'); return; }
    setState(()=> loading=true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: emailC.text.trim(), password: passC.text.trim());
      final email = cred.user!.email??'';
      final isAdmin = email.toLowerCase()=='mugabibenjamin14@gmail.com';
      final p = await SharedPreferences.getInstance();
      await p.setBool('logged', true);
      await p.setString('email', email);
      await p.setBool('isAdmin', isAdmin);
      if(!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: email, isAdmin: isAdmin)));
    } catch(e) { setState(()=> err=e.toString()); }
    setState(()=> loading=false);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, iconTheme: const IconThemeData(color: Colors.white), title: const Text('Register', style: TextStyle(color: Colors.white))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: emailC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:12),
            TextField(controller: passC, obscureText: true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:12),
            TextField(controller: confirmC, obscureText: true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Confirm', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            if(err.isNotEmpty) Padding(padding: const EdgeInsets.only(top:10), child: Text(err, style: const TextStyle(color: Colors.red))),
            const SizedBox(height:20),
            SizedBox(width: double.infinity, height:50, child: ElevatedButton(onPressed: loading ? null : register, style: ElevatedButton.styleFrom(backgroundColor: kBlue), child: loading ? const IPhoneLoader() : const Text('REGISTER', style: TextStyle(color: Colors.white)))),
          ],
        ),
      ),
    );
  }
}
class MainNav extends StatefulWidget {
  final String email; final bool isAdmin;
  const MainNav({super.key, required this.email, required this.isAdmin});
  @override
  State<MainNav> createState() => _MainNavState();
}
class _MainNavState extends State<MainNav> {
  int idx = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeFull(email: widget.email, isAdmin: widget.isAdmin),
      const MoviesFullPage(),
      const SeriesFullPage(),
      const HistoryPage(),
      ProfileFull(email: widget.email, isAdmin: widget.isAdmin, onTheme: (){}),
    ];
    return Scaffold(
      backgroundColor: kBg,
      body: pages[idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        backgroundColor: const Color(0xFF0F172A),
        selectedItemColor: kBlue,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        onTap: (i)=> setState(()=> idx=i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'Movies'),
          BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'Series'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class LiquidSearchBar extends StatelessWidget {
  final VoidCallback onTap; final VoidCallback onNotif; final VoidCallback onDownload;
  const LiquidSearchBar({super.key, required this.onTap, required this.onNotif, required this.onDownload});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal:14),
                decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
                child: const Row(children: [Icon(Icons.search, color: Colors.white54), SizedBox(width:8), Text('Search VJ / Genre...', style: TextStyle(color: Colors.white54, fontSize:13))]),
              ),
            ),
          ),
          const SizedBox(width:8),
          GestureDetector(onTap: onNotif, child: Container(width:46, height:46, decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.notifications, color: Colors.white))),
          const SizedBox(width:8),
          GestureDetector(onTap: onDownload, child: Container(width:46, height:46, decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.download, color: Colors.white))),
        ],
      ),
    );
  }
}

class HomeFull extends StatefulWidget {
  final String email; final bool isAdmin;
  const HomeFull({super.key, required this.email, required this.isAdmin});
  @override
  State<HomeFull> createState() => HomeFullState();
}
class HomeFullState extends State<HomeFull> {
  DatabaseReference? ref;
  DatabaseReference? refVj;
  DatabaseReference? refGenres;
  List<String> vjList = ['All'];
  List<String> genreList = ['All'];
  List<String> favIds = [];
  List<String> historyIds = [];

  @override
  void initState() {
    super.initState();
    try {
      ref = FirebaseDatabase.instance.ref('movies');
      refVj = FirebaseDatabase.instance.ref('settings/vj_names');
      refGenres = FirebaseDatabase.instance.ref('settings/genres');
    } catch(e){}
    loadCats();
    loadFav();
    loadHistory();
  }

  loadCats() async {
    try {
      final s1 = await refVj?.get();
      if(s1!=null && s1.exists && s1.value!=null) {
        final m = Map<String,dynamic>.from(s1.value as Map);
        if(mounted) setState(()=> vjList = ['All', ...m.values.map((e)=> e.toString())]);
      }
    } catch(e){}
    try {
      final s2 = await refGenres?.get();
      if(s2!=null && s2.exists && s2.value!=null) {
        final m = Map<String,dynamic>.from(s2.value as Map);
        if(mounted) setState(()=> genreList = ['All', ...m.values.map((e)=> e.toString())]);
      }
    } catch(e){}
  }

  loadFav() async {
    final p = await SharedPreferences.getInstance();
    if(mounted) setState(()=> favIds = p.getStringList('favs')??[]);
  }
  loadHistory() async {
    final p = await SharedPreferences.getInstance();
    if(mounted) setState(()=> historyIds = p.getStringList('watch_history')??[]);
  }

  toggleFav(String id) async {
    final p = await SharedPreferences.getInstance();
    if(favIds.contains(id)) { favIds.remove(id); } else { favIds.add(id); }
    await p.setStringList('favs', favIds);
    if(mounted) setState((){});
  }

  openSearch() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) {
        String selVj = 'All';
        String selGenre = 'All';
        return StatefulBuilder(builder: (c,setM){
          return Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              shrinkWrap: true,
              children: [
                const Text('Search by Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize:16)),
                const SizedBox(height:12),
                const Text('VJ', style: TextStyle(color: Colors.white70)),
                Wrap(spacing:6, children: vjList.map((v)=> ChoiceChip(label: Text(v, style: const TextStyle(fontSize:11)), selected: selVj==v, selectedColor: kBlue, onSelected: (s){ setM(()=> selVj=v); Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_)=> FilterPage(vj: selVj, genre: selGenre))); })).toList()),
                const SizedBox(height:12),
                const Text('Genre', style: TextStyle(color: Colors.white70)),
                Wrap(spacing:6, children: genreList.map((g)=> ChoiceChip(label: Text(g, style: const TextStyle(fontSize:11)), selected: selGenre==g, selectedColor: kBlue, onSelected: (s){ setM(()=> selGenre=g); Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_)=> FilterPage(vj: selVj, genre: g))); })).toList()),
              ],
            ),
          );
        });
      },
    );
  }

  Widget section(String title, List<MapEntry<String, dynamic>> items) {
    if(items.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal:12, vertical:8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize:16)),
              TextButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> SeeMorePage(title: title, items: items))), child: const Text('See More', style: TextStyle(color: kBlue, fontSize:12))),
            ],
          ),
        ),
        SizedBox(
          height: 165,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal:12),
            itemCount: items.length,
            itemBuilder: (c,i){
              final m = Map<String,dynamic>.from(items[i].value as Map);
              final isFav = favIds.contains(items[i].key);
              final views = m['views']??0;
              return GestureDetector(
                onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: items[i].key, onFav: (){ toggleFav(items[i].key); }, isFav: isFav))),
                child: Container(
                  width: 120,
                  margin: const EdgeInsets.only(right:8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??''),
                            if(isFav) const Positioned(top:4, left:4, child: Icon(Icons.favorite, size:14, color: Colors.red)),
                            Positioned(bottom:4, left:4, child: Container(padding: const EdgeInsets.symmetric(horizontal:4, vertical:1), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(4)), child: Row(children: [const Icon(Icons.visibility, size:10, color: Colors.white70), const SizedBox(width:2), Text('$views', style: const TextStyle(color: Colors.white70, fontSize:9))]))),
                          ],
                        ),
                      ),
                      const SizedBox(height:4),
                      Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:11, fontWeight: FontWeight.w500), maxLines:1, overflow: TextOverflow.ellipsis),
                      Text(m['vj']??'VJ', style: const TextStyle(color: Colors.white38, fontSize:9), maxLines:1),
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

  @override
  Widget build(BuildContext context) {
    if(ref==null) {
      return SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.cloud_off, size:60, color: Colors.red),
              SizedBox(height:12),
              Text('Firebase not configured!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    }
    return SafeArea(
      child: Column(
        children: [
          LiquidSearchBar(onTap: openSearch, onNotif: (){ Navigator.push(context, MaterialPageRoute(builder: (_)=> const NotificationsPage())); }, onDownload: (){ Navigator.push(context, MaterialPageRoute(builder: (_)=> const DownloadsPage())); }),
          Expanded(
            child: StreamBuilder(
              stream: ref!.onValue,
              builder: (context, snapshot) {
                if(snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: IPhoneLoader());
                }
                if(!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                  return const Center(child: Text('No Movies Yet - Add in Admin', style: TextStyle(color: Colors.white54)));
                }
                final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
                final allEntries = data.entries.toList();
                allEntries.shuffle();
                final latest = allEntries.take(10).toList();
                final trending = allEntries.reversed.take(10).toList();
                return ListView(
                  children: [
                    section("Latest Movies", latest),
                    section("Trending Now", trending),
                    section("All Movies", allEntries),
                    const SizedBox(height:20),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class MoviesFullPage extends StatefulWidget {
  const MoviesFullPage({super.key});
  @override
  State<MoviesFullPage> createState() => _MoviesFullPageState();
}
class _MoviesFullPageState extends State<MoviesFullPage> {
  DatabaseReference? ref;
  @override
  void initState() { super.initState(); try { ref = FirebaseDatabase.instance.ref('movies'); } catch(e){} }
  @override
  Widget build(BuildContext context) {
    if(ref==null) return const SafeArea(child: Center(child: IPhoneLoader()));
    return SafeArea(
      child: Column(
        children: [
          const Padding(padding: EdgeInsets.all(16), child: Row(children: [Icon(Icons.movie, color: kBlue), SizedBox(width:8), Text('All Movies', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize:18))])),
          Expanded(
            child: StreamBuilder(
              stream: ref!.onValue,
              builder: (context, snap) {
                if(!snap.hasData || snap.data?.snapshot.value==null) return const Center(child: IPhoneLoader());
                final data = Map<String,dynamic>.from(snap.data!.snapshot.value as Map);
                final list = data.entries.toList();
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.65, crossAxisSpacing: 8, mainAxisSpacing: 8),
                  itemCount: list.length,
                  itemBuilder: (c,i){
                    final m = Map<String,dynamic>.from(list[i].value as Map);
                    return GestureDetector(
                      onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: list[i].key, onFav: (){}, isFav: false))),
                      child: Column(
                        children: [
                          Expanded(child: SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??'')),
                          const SizedBox(height:4),
                          Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:9), maxLines:1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SeriesFullPage extends StatelessWidget {
  const SeriesFullPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.tv, color: kBlue, size:50),
            SizedBox(height:10),
            Text('Series Coming Soon', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage> {
  List<String> ids = [];
  @override
  void initState() { super.initState(); load(); }
  load() async {
    final p = await SharedPreferences.getInstance();
    if(mounted) setState(()=> ids = p.getStringList('watch_history')??[]);
  }
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(padding: const EdgeInsets.all(16), child: Row(children: [const Icon(Icons.history, color: kBlue), const SizedBox(width:8), Text('Watch History (${ids.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])),
          Expanded(
            child: ids.isEmpty ? const Center(child: Text('No history yet', style: TextStyle(color: Colors.white54))) : ListView.builder(
              itemCount: ids.length,
              itemBuilder: (c,i)=> ListTile(
                leading: const Icon(Icons.history, color: Colors.white54),
                title: Text(ids[i], style: const TextStyle(color: Colors.white, fontSize:12)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white24, size:18),
                  onPressed: () async {
                    final p = await SharedPreferences.getInstance();
                    ids.removeAt(i);
                    await p.setStringList('watch_history', ids);
                    setState((){});
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileFull extends StatelessWidget {
  final String email; final bool isAdmin; final VoidCallback onTheme;
  const ProfileFull({super.key, required this.email, required this.isAdmin, required this.onTheme});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height:20),
            const CircleAvatar(radius:40, backgroundColor: kBlue, child: Icon(Icons.person, size:40, color: Colors.white)),
            const SizedBox(height:12),
            Text(email, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text(isAdmin ? 'ADMIN - BLUE EDITION' : 'USER', style: TextStyle(color: isAdmin ? kBlue : Colors.white54, fontSize:12)),
            const SizedBox(height:20),
            if(isAdmin) SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.admin_panel_settings), label: const Text('Admin Panel'), style: ElevatedButton.styleFrom(backgroundColor: kBlue), onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> AdminFullPage())))),
            const SizedBox(height:12),
            SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.logout), label: const Text('Logout'), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), onPressed: () async { final p=await SharedPreferences.getInstance(); await p.clear(); await FirebaseAuth.instance.signOut(); await GoogleSignIn().signOut(); if(context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_)=> LoginScreen(onTheme: onTheme)), (r)=> false); })),
            const SizedBox(height:20),
            const Text('ONYX MOVIES BLUE v5 - iPhone Loading', style: TextStyle(color: Colors.white24, fontSize:10)),
          ],
        ),
      ),
    );
  }
}

class FilterPage extends StatelessWidget {
  final String vj; final String genre;
  const FilterPage({super.key, required this.vj, required this.genre});
  @override
  Widget build(BuildContext context) {
    final ref = FirebaseDatabase.instance.ref('movies');
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: Text('$vj | $genre', style: const TextStyle(color: Colors.white, fontSize:14))),
      body: StreamBuilder(
        stream: ref.onValue,
        builder: (context, snap) {
          if(!snap.hasData || snap.data?.snapshot.value==null) return const Center(child: IPhoneLoader());
          final data = Map<String,dynamic>.from(snap.data!.snapshot.value as Map);
          final filtered = data.entries.where((e){ final m=Map<String,dynamic>.from(e.value as Map); final mvj=(m['vj']??'All').toString(); final mgenre=(m['genre']??'All').toString(); return (vj=='All' || mvj==vj) && (genre=='All' || mgenre==genre); }).toList();
          if(filtered.isEmpty) return const Center(child: Text('No results', style: TextStyle(color: Colors.white54)));
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.65, crossAxisSpacing: 8, mainAxisSpacing: 8),
            itemCount: filtered.length,
            itemBuilder: (c,i){
              final m=Map<String,dynamic>.from(filtered[i].value as Map);
              return GestureDetector(onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: filtered[i].key, onFav: (){}, isFav: false))), child: Column(children: [Expanded(child: SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??'')), Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:9), maxLines:1)]));
            },
          );
        },
      ),
    );
  }
}

class SeeMorePage extends StatelessWidget {
  final String title; final List<MapEntry<String, dynamic>> items;
  const SeeMorePage({super.key, required this.title, required this.items});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: Text(title, style: const TextStyle(color: Colors.white))),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.65, crossAxisSpacing: 8, mainAxisSpacing: 8),
        itemCount: items.length,
        itemBuilder: (c,i){
          final m=Map<String,dynamic>.from(items[i].value as Map);
          return GestureDetector(onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: items[i].key, onFav: (){}, isFav: false))), child: Column(children: [Expanded(child: SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??'')), Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:9), maxLines:1)]));
        },
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  final Map<String,dynamic> movie; final String id; final VoidCallback onFav; final bool isFav;
  const PlayerPage({super.key, required this.movie, required this.id, required this.onFav, required this.isFav});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}
class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? vidCtrl;
  ChewieController? chewCtrl;
  bool loading = true;
  bool isDownloading = false;
  double progress = 0;

  @override
  void initState() {
    super.initState();
    initVid();
    addHistory();
    incrementViews();
  }

  addHistory() async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList('watch_history')??[];
    if(!list.contains(widget.id)) {
      list.insert(0, widget.id);
      if(list.length>50) list.removeLast();
      await p.setStringList('watch_history', list);
    }
  }
  incrementViews() async {
    try {
      final ref = FirebaseDatabase.instance.ref('movies/${widget.id}/views');
      final snap = await ref.get();
      int cur = 0;
      if(snap.exists) cur = int.tryParse(snap.value.toString())??0;
      await ref.set(cur+1);
    } catch(e){}
  }

  initVid() async {
    try {
      final url = widget.movie['videoUrl']??'';
      if(url.isEmpty) { if(mounted) setState(()=> loading=false); return; }
      vidCtrl = VideoPlayerController.networkUrl(Uri.parse(url));
      await vidCtrl!.initialize();
      chewCtrl = ChewieController(videoPlayerController: vidCtrl!, autoPlay: true, looping: false, materialProgressColors: ChewieProgressColors(playedColor: kBlue, handleColor: kBlue, bufferedColor: Colors.white24, backgroundColor: Colors.white10));
      if(mounted) setState(()=> loading=false);
    } catch(e) {
      if(mounted) setState(()=> loading=false);
    }
  }

  downloadFile() async {
    try {
      setState(()=> isDownloading=true);
      await Permission.storage.request();
      try { await Permission.manageExternalStorage.request(); } catch(e){}
      final dio = Dio();
      final dir = await getApplicationDocumentsDirectory();
      final moviesDir = Directory('${dir.path}/OnyxMovies');
      if(!await moviesDir.exists()) await moviesDir.create(recursive:true);
      final savePath = '${moviesDir.path}/${widget.movie['title']??widget.id}.mp4';
      await dio.download(widget.movie['videoUrl'], savePath, onReceiveProgress: (rec, total){ if(total!=-1){ if(mounted) setState(()=> progress=rec/total); } });
      if(mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved to $savePath'), backgroundColor: kBlue)); setState(()=> isDownloading=false); }
    } catch(e) {
      if(mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Download failed: $e'))); setState(()=> isDownloading=false); }
    }
  }

  @override
  void dispose() { vidCtrl?.dispose(); chewCtrl?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final title = widget.movie['title']??'No Title';
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: Text(title, style: const TextStyle(color: Colors.white, fontSize:14)), actions: [IconButton(icon: Icon(widget.isFav ? Icons.favorite : Icons.favorite_border, color: widget.isFav ? Colors.red : Colors.white), onPressed: widget.onFav), IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: ()=> Share.share(widget.movie['videoUrl']??''))]),
      body: ListView(
        children: [
          AspectRatio(aspectRatio: 16/9, child: loading ? const Center(child: IPhoneLoader()) : (chewCtrl!=null ? Chewie(controller: chewCtrl!) : Container(color: Colors.black, child: const Center(child: Icon(Icons.videocam_off, color: Colors.white24, size:40))))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize:20, fontWeight: FontWeight.bold)),
                const SizedBox(height:6),
                Row(children: [Container(padding: const EdgeInsets.symmetric(horizontal:8, vertical:4), decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(6)), child: Text(widget.movie['vj']??'VJ', style: const TextStyle(color: Colors.white, fontSize:10, fontWeight: FontWeight.bold))), const SizedBox(width:8), Text(widget.movie['genre']??'Movie', style: const TextStyle(color: Colors.white54, fontSize:12))]),
                const SizedBox(height:16),
                if(isDownloading) Column(children: [LinearProgressIndicator(value: progress, backgroundColor: Colors.white10, valueColor: const AlwaysStoppedAnimation(kBlue)), const SizedBox(height:4), Text('${(progress*100).toStringAsFixed(0)}% downloading...', style: const TextStyle(color: Colors.white54, fontSize:11))]) else SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.download, color: Colors.white), label: const Text('DOWNLOAD TO Movies/Onyx', style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: kBlue, padding: const EdgeInsets.symmetric(vertical:12)), onPressed: downloadFile)),
                const SizedBox(height:8),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.play_arrow, color: Colors.white), label: const Text('WATCH FULL', style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B)), onPressed: (){ vidCtrl?.play(); })),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg, appBar: AppBar(backgroundColor: kBg, title: const Text('Downloads', style: TextStyle(color: Colors.white))), body: const Center(child: Text('Downloads stored in App Documents/OnyxMovies', style: TextStyle(color: Colors.white54))));
  }
}
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg, appBar: AppBar(backgroundColor: kBg, title: const Text('Notifications', style: TextStyle(color: Colors.white))), body: const Center(child: Text('No new notifications', style: TextStyle(color: Colors.white54))));
  }
}
class AdminFullPage extends StatelessWidget {
  AdminFullPage({super.key});
  final db = FirebaseDatabase.instance.ref();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('Admin - BLUE', style: TextStyle(color: Colors.white))),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.admin_panel_settings, color: kBlue, size:60),
            const SizedBox(height:12),
            const Text('Admin Panel', style: TextStyle(color: Colors.white, fontSize:18)),
            const SizedBox(height:20),
            ElevatedButton(onPressed: () async { try{ await db.child('settings/test').set('blue_working_${DateTime.now()}'); if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Firebase Write OK - BLUE EDITION WORKING'))); }catch(e){ if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'))); } }, child: const Text('Test Firebase Write')),
          ],
        ),
      ),
    );
  }
}
