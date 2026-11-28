import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

const Color kBlue = Color(0xFF0A84FF);
const Color kBg = Color(0xFF081B4D);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); } catch(e){}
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
  void initState() { super.initState(); ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(); }
  @override
  void dispose() { ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return RotationTransition(turns: ctrl, child: const Icon(Icons.refresh_rounded, color: kBlue, size: 32));
  }
}

class SafePoster extends StatelessWidget {
  final String base64Str; final String vjCorner;
  const SafePoster({super.key, required this.base64Str, this.vjCorner=''});
  @override
  Widget build(BuildContext context) {
    Widget img;
    try {
      if(base64Str.isEmpty) throw 'empty';
      img = Image.memory(base64Decode(base64Str), fit: BoxFit.cover);
    } catch(e) {
      img = Container(color: const Color(0xFF1E293B), child: const Center(child: Icon(Icons.movie, color: Colors.white24, size: 40)));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          img,
          if(vjCorner.isNotEmpty) Positioned(top:4, right:4, child: Container(padding: const EdgeInsets.symmetric(horizontal:5, vertical:2), decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(6)), child: Text(vjCorner, style: const TextStyle(color: Colors.white, fontSize:8, fontWeight: FontWeight.bold)))),
        ],
      ),
    );
  }
}

class SplashScreen extends StatefulWidget { const SplashScreen({super.key}); @override State<SplashScreen> createState()=> _SplashScreenState(); }
class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState(){ super.initState(); check(); }
  check() async {
    await Future.delayed(const Duration(seconds:2));
    final p = await SharedPreferences.getInstance();
    final logged = p.getBool('logged')??false;
    if(!mounted) return;
    if(logged) { Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: p.getString('email')??'', isAdmin: p.getBool('isAdmin')??false))); }
    else { Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> const LoginScreen())); }
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: kBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.play_circle_fill, color: kBlue, size:80),
            SizedBox(height:12),
            Text('ONYX MOVIES', style: TextStyle(color: Colors.white, fontSize:22, fontWeight: FontWeight.bold)),
            Text('BLUE LITE', style: TextStyle(color: Colors.white54, fontSize:11, letterSpacing:2)),
            SizedBox(height:20),
            IPhoneLoader(),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget { const LoginScreen({super.key}); @override State<LoginScreen> createState()=> _LoginScreenState(); }
class _LoginScreenState extends State<LoginScreen> {
  final emailC = TextEditingController(); final passC = TextEditingController();
  bool loading=false; String err='';
  login() async {
    setState(()=> loading=true);
    try{
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: emailC.text.trim(), password: passC.text.trim());
      final email = cred.user!.email??'';
      final isAdmin = email.toLowerCase()=='mugabibenjamin14@gmail.com' || email.toLowerCase()=='rachetyaz900@gmail.com';
      final p = await SharedPreferences.getInstance();
      await p.setBool('logged', true); await p.setString('email', email); await p.setBool('isAdmin', isAdmin);
      if(!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: email, isAdmin: isAdmin)));
    }catch(e){ setState(()=> err=e.toString()); }
    setState(()=> loading=false);
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('Login', style: TextStyle(color: Colors.white))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children:[
          TextField(controller: emailC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height:12),
          TextField(controller: passC, obscureText:true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          if(err.isNotEmpty) Padding(padding: const EdgeInsets.only(top:10), child: Text(err, style: const TextStyle(color: Colors.red, fontSize:11))),
          const SizedBox(height:20),
          SizedBox(width:double.infinity, height:50, child: ElevatedButton(onPressed: loading?null:login, style: ElevatedButton.styleFrom(backgroundColor: kBlue), child: loading?const IPhoneLoader():const Text('LOGIN', style: TextStyle(color: Colors.white)))),
          TextButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> const RegisterScreen())), child: const Text('Create Account', style: TextStyle(color: kBlue))),
        ]),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget { const RegisterScreen({super.key}); @override State<RegisterScreen> createState()=> _RegisterScreenState(); }
class _RegisterScreenState extends State<RegisterScreen> {
  final emailC = TextEditingController(); final passC = TextEditingController();
  bool loading=false; String err='';
  register() async {
    setState(()=> loading=true);
    try{
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: emailC.text.trim(), password: passC.text.trim());
      final email = cred.user!.email??'';
      final p = await SharedPreferences.getInstance();
      await p.setBool('logged', true); await p.setString('email', email); await p.setBool('isAdmin', false);
      if(!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_)=> MainNav(email: email, isAdmin: false)));
    }catch(e){ setState(()=> err=e.toString()); }
    setState(()=> loading=false);
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('Register', style: TextStyle(color: Colors.white))),
      body: Padding(padding: const EdgeInsets.all(20), child: Column(children:[
        TextField(controller: emailC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height:12),
        TextField(controller: passC, obscureText:true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        if(err.isNotEmpty) Text(err, style: const TextStyle(color: Colors.red)),
        const SizedBox(height:20),
        SizedBox(width:double.infinity, height:50, child: ElevatedButton(onPressed: loading?null:register, style: ElevatedButton.styleFrom(backgroundColor: kBlue), child: loading?const IPhoneLoader():const Text('REGISTER', style: TextStyle(color: Colors.white)))),
      ])),
    );
  }
}
class MainNav extends StatefulWidget {
  final String email; final bool isAdmin;
  const MainNav({super.key, required this.email, required this.isAdmin});
  @override State<MainNav> createState()=> _MainNavState();
}
class _MainNavState extends State<MainNav> {
  int idx=0;
  @override Widget build(BuildContext context){
    final pages=[
      HomeFull(email: widget.email, isAdmin: widget.isAdmin),
      const MoviesFullPage(),
      const FavoritesPage(),
      ProfileFull(email: widget.email, isAdmin: widget.isAdmin),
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
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Favs'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomeFull extends StatefulWidget {
  final String email; final bool isAdmin;
  const HomeFull({super.key, required this.email, required this.isAdmin});
  @override State<HomeFull> createState()=> HomeFullState();
}
class HomeFullState extends State<HomeFull> {
  DatabaseReference? ref;
  List<String> favIds=[];
  @override void initState(){
    super.initState();
    try{ ref=FirebaseDatabase.instance.ref('movies'); }catch(e){}
    loadFav();
  }
  loadFav() async { final p=await SharedPreferences.getInstance(); if(mounted) setState(()=> favIds=p.getStringList('favs')??[]); }
  toggleFav(String id) async {
    final p=await SharedPreferences.getInstance();
    if(favIds.contains(id)) favIds.remove(id); else favIds.add(id);
    await p.setStringList('favs', favIds);
    if(mounted) setState((){});
  }
  Widget section(String title, List<MapEntry<String,dynamic>> items){
    if(items.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:[
        Padding(padding: const EdgeInsets.symmetric(horizontal:12, vertical:8), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children:[Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize:16)), TextButton(onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> SeeMorePage(title: title, items: items))), child: const Text('See More', style: TextStyle(color: kBlue, fontSize:12)))])),
        SizedBox(
          height:165,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal:12),
            itemCount: items.length,
            itemBuilder: (c,i){
              final m=Map<String,dynamic>.from(items[i].value as Map);
              final isFav=favIds.contains(items[i].key);
              final views=m['views']??0;
              return GestureDetector(
                onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: items[i].key, onFav: (){ toggleFav(items[i].key); }, isFav: isFav))),
                child: Container(
                  width:120, margin: const EdgeInsets.only(right:8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children:[
                      Expanded(child: Stack(children:[SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??''), if(isFav) const Positioned(top:4, left:4, child: Icon(Icons.favorite, size:14, color: Colors.red)), Positioned(bottom:4, left:4, child: Container(padding: const EdgeInsets.symmetric(horizontal:4, vertical:1), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(4)), child: Row(children:[const Icon(Icons.visibility, size:10, color: Colors.white70), const SizedBox(width:2), Text('$views', style: const TextStyle(color: Colors.white70, fontSize:9))])))])),
                      const SizedBox(height:4),
                      Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:11), maxLines:1, overflow: TextOverflow.ellipsis),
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
  @override Widget build(BuildContext context){
    if(ref==null) return const SafeArea(child: Center(child: Text('Firebase not ready', style: TextStyle(color: Colors.white))));
    return SafeArea(
      child: Column(
        children:[
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              height:46,
              padding: const EdgeInsets.symmetric(horizontal:14),
              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
              child: const Row(children:[Icon(Icons.search, color: Colors.white54), SizedBox(width:8), Text('ONYX BLUE - Latest Movies', style: TextStyle(color: Colors.white54, fontSize:13))]),
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: ref!.onValue,
              builder: (context,snap){
                if(snap.connectionState==ConnectionState.waiting) return const Center(child: IPhoneLoader());
                if(!snap.hasData || snap.data?.snapshot.value==null) return const Center(child: Text('No Movies Yet', style: TextStyle(color: Colors.white54)));
                final data=Map<String,dynamic>.from(snap.data!.snapshot.value as Map);
                final all=data.entries.toList();
                final latest=all.take(10).toList();
                final trending=all.reversed.take(10).toList();
                return ListView(children:[section('Latest Movies', latest), section('Trending Now', trending), section('All Movies', all), const SizedBox(height:20)]);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MoviesFullPage extends StatefulWidget { const MoviesFullPage({super.key}); @override State<MoviesFullPage> createState()=> _MoviesFullPageState(); }
class _MoviesFullPageState extends State<MoviesFullPage> {
  DatabaseReference? ref;
  @override void initState(){ super.initState(); try{ ref=FirebaseDatabase.instance.ref('movies'); }catch(e){} }
  @override Widget build(BuildContext context){
    if(ref==null) return const SafeArea(child: Center(child: IPhoneLoader()));
    return SafeArea(
      child: Column(
        children:[
          const Padding(padding: EdgeInsets.all(16), child: Row(children:[Icon(Icons.movie, color: kBlue), SizedBox(width:8), Text('All Movies', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize:18))])),
          Expanded(
            child: StreamBuilder(
              stream: ref!.onValue,
              builder: (context,snap){
                if(!snap.hasData || snap.data?.snapshot.value==null) return const Center(child: IPhoneLoader());
                final data=Map<String,dynamic>.from(snap.data!.snapshot.value as Map);
                final list=data.entries.toList();
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.65, crossAxisSpacing:8, mainAxisSpacing:8),
                  itemCount: list.length,
                  itemBuilder: (c,i){
                    final m=Map<String,dynamic>.from(list[i].value as Map);
                    return GestureDetector(
                      onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: list[i].key, onFav: (){}, isFav: false))),
                      child: Column(children:[Expanded(child: SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??'')), const SizedBox(height:4), Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:9), maxLines:1, overflow: TextOverflow.ellipsis)]),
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

class FavoritesPage extends StatefulWidget { const FavoritesPage({super.key}); @override State<FavoritesPage> createState()=> _FavoritesPageState(); }
class _FavoritesPageState extends State<FavoritesPage> {
  List<String> favIds=[];
  @override void initState(){ super.initState(); load(); }
  load() async { final p=await SharedPreferences.getInstance(); if(mounted) setState(()=> favIds=p.getStringList('favs')??[]); }
  @override Widget build(BuildContext context){
    return SafeArea(
      child: Column(
        children:[
          Padding(padding: const EdgeInsets.all(16), child: Row(children:[const Icon(Icons.favorite, color: Colors.red), const SizedBox(width:8), Text('Favorites (${favIds.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])),
          Expanded(child: favIds.isEmpty ? const Center(child: Text('No favorites yet', style: TextStyle(color: Colors.white54))) : ListView.builder(itemCount: favIds.length, itemBuilder: (c,i)=> ListTile(leading: const Icon(Icons.movie, color: kBlue), title: Text(favIds[i], style: const TextStyle(color: Colors.white, fontSize:12)), trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.white24), onPressed: () async { final p=await SharedPreferences.getInstance(); favIds.removeAt(i); await p.setStringList('favs', favIds); setState((){}); })))),
        ],
      ),
    );
  }
}
class SeeMorePage extends StatelessWidget {
  final String title; final List<MapEntry<String,dynamic>> items;
  const SeeMorePage({super.key, required this.title, required this.items});
  @override Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: Text(title, style: const TextStyle(color: Colors.white))),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3, childAspectRatio:0.65, crossAxisSpacing:8, mainAxisSpacing:8),
        itemCount: items.length,
        itemBuilder: (c,i){
          final m=Map<String,dynamic>.from(items[i].value as Map);
          return GestureDetector(
            onTap: ()=> Navigator.push(c, MaterialPageRoute(builder: (_)=> PlayerPage(movie: m, id: items[i].key, onFav: (){}, isFav: false))),
            child: Column(children:[Expanded(child: SafePoster(base64Str: m['posterBase64']??'', vjCorner: m['vj']??'')), Text(m['title']??'', style: const TextStyle(color: Colors.white, fontSize:9), maxLines:1)]),
          );
        },
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  final Map<String,dynamic> movie; final String id; final VoidCallback onFav; final bool isFav;
  const PlayerPage({super.key, required this.movie, required this.id, required this.onFav, required this.isFav});
  @override State<PlayerPage> createState()=> _PlayerPageState();
}
class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? vidCtrl;
  bool loading=true;
  bool isDownloading=false;
  double progress=0;

  @override void initState(){ super.initState(); initVid(); incViews(); }

  incViews() async {
    try{
      final ref=FirebaseDatabase.instance.ref('movies/${widget.id}/views');
      final snap=await ref.get();
      int cur=0; if(snap.exists) cur=int.tryParse(snap.value.toString())??0;
      await ref.set(cur+1);
    }catch(e){}
  }

  initVid() async {
    try{
      final url=widget.movie['videoUrl']??'';
      if(url.isEmpty){ if(mounted) setState(()=> loading=false); return; }
      vidCtrl=VideoPlayerController.networkUrl(Uri.parse(url));
      await vidCtrl!.initialize();
      await vidCtrl!.play();
      if(mounted) setState(()=> loading=false);
    }catch(e){ if(mounted) setState(()=> loading=false); }
  }

  downloadFile() async {
    try{
      setState(()=> isDownloading=true);
      await Permission.storage.request();
      final dio=Dio();
      final dir=await getApplicationDocumentsDirectory();
      final moviesDir=Directory('${dir.path}/OnyxMovies');
      if(!await moviesDir.exists()) await moviesDir.create(recursive:true);
      final savePath='${moviesDir.path}/${widget.movie['title']??widget.id}.mp4';
      await dio.download(widget.movie['videoUrl'], savePath, onReceiveProgress: (rec,total){ if(total!=-1){ if(mounted) setState(()=> progress=rec/total); }});
      if(mounted){ ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved: $savePath'), backgroundColor: kBlue)); setState(()=> isDownloading=false); }
    }catch(e){ if(mounted){ ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Download failed: $e'))); setState(()=> isDownloading=false); } }
  }

  @override void dispose(){ vidCtrl?.dispose(); super.dispose(); }

  @override Widget build(BuildContext context){
    final title=widget.movie['title']??'No Title';
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: Text(title, style: const TextStyle(color: Colors.white, fontSize:14)), actions:[IconButton(icon: Icon(widget.isFav?Icons.favorite:Icons.favorite_border, color: widget.isFav?Colors.red:Colors.white), onPressed: widget.onFav), IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: ()=> Share.share(widget.movie['videoUrl']??''))]),
      body: ListView(
        children:[
          AspectRatio(aspectRatio:16/9, child: loading?const Center(child: IPhoneLoader()): (vidCtrl!=null && vidCtrl!.value.isInitialized ? VideoPlayer(vidCtrl!) : Container(color: Colors.black, child: const Center(child: Icon(Icons.videocam_off, color: Colors.white24, size:40))))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:[
                Text(title, style: const TextStyle(color: Colors.white, fontSize:20, fontWeight: FontWeight.bold)),
                const SizedBox(height:6),
                Row(children:[Container(padding: const EdgeInsets.symmetric(horizontal:8, vertical:4), decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(6)), child: Text(widget.movie['vj']??'VJ', style: const TextStyle(color: Colors.white, fontSize:10, fontWeight: FontWeight.bold))), const SizedBox(width:8), Text(widget.movie['genre']??'Movie', style: const TextStyle(color: Colors.white54, fontSize:12))]),
                const SizedBox(height:16),
                if(isDownloading) Column(children:[LinearProgressIndicator(value: progress, backgroundColor: Colors.white10, valueColor: const AlwaysStoppedAnimation(kBlue)), const SizedBox(height:4), Text('${(progress*100).toStringAsFixed(0)}% downloading...', style: const TextStyle(color: Colors.white54, fontSize:11))]) else SizedBox(width:double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.download, color: Colors.white), label: const Text('DOWNLOAD', style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: kBlue, padding: const EdgeInsets.symmetric(vertical:12)), onPressed: downloadFile)),
                const SizedBox(height:8),
                SizedBox(width:double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.play_arrow, color: Colors.white), label: const Text('PLAY / PAUSE', style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B)), onPressed: (){ if(vidCtrl!.value.isPlaying) vidCtrl!.pause(); else vidCtrl!.play(); setState((){}); })),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileFull extends StatelessWidget {
  final String email; final bool isAdmin;
  const ProfileFull({super.key, required this.email, required this.isAdmin});
  @override Widget build(BuildContext context){
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children:[
            const SizedBox(height:20),
            const CircleAvatar(radius:40, backgroundColor: kBlue, child: Icon(Icons.person, size:40, color: Colors.white)),
            const SizedBox(height:12),
            Text(email, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text(isAdmin?'ADMIN BLUE':'USER', style: TextStyle(color: isAdmin?kBlue:Colors.white54, fontSize:12)),
            const SizedBox(height:20),
            if(isAdmin) SizedBox(width:double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.admin_panel_settings), label: const Text('Admin Upload'), style: ElevatedButton.styleFrom(backgroundColor: kBlue), onPressed: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> const AdminUploadPage())))),
            const SizedBox(height:12),
            SizedBox(width:double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.logout), label: const Text('Logout'), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), onPressed: () async { final p=await SharedPreferences.getInstance(); await p.clear(); await FirebaseAuth.instance.signOut(); if(context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_)=> const LoginScreen()), (r)=> false); })),
            const SizedBox(height:20),
            const Text('ONYX BLUE LITE v6 - No Fingerprint - Clean Build', style: TextStyle(color: Colors.white24, fontSize:10)),
          ],
        ),
      ),
    );
  }
}

class AdminUploadPage extends StatefulWidget { const AdminUploadPage({super.key}); @override State<AdminUploadPage> createState()=> _AdminUploadPageState(); }
class _AdminUploadPageState extends State<AdminUploadPage> {
  final titleC=TextEditingController(); final urlC=TextEditingController(); final vjC=TextEditingController(text:'VJ JINGO'); final genreC=TextEditingController(text:'Action'); final posterC=TextEditingController();
  bool loading=false;
  upload() async {
    if(titleC.text.isEmpty || urlC.text.isEmpty){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and Video URL required'))); return; }
    setState(()=> loading=true);
    try{
      final ref=FirebaseDatabase.instance.ref('movies').push();
      await ref.set({
        'title': titleC.text.trim(),
        'videoUrl': urlC.text.trim(),
        'vj': vjC.text.trim(),
        'genre': genreC.text.trim(),
        'posterBase64': posterC.text.trim(),
        'views': 0,
        'createdAt': DateTime.now().toIso8601String(),
      });
      if(mounted){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Movie Uploaded!'), backgroundColor: kBlue)); titleC.clear(); urlC.clear(); posterC.clear(); }
    }catch(e){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'))); }
    setState(()=> loading=false);
  }
  @override Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('Admin Upload', style: TextStyle(color: Colors.white))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children:[
            TextField(controller: titleC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Movie Title', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:10),
            TextField(controller: urlC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Video URL (mp4 direct link)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:10),
            Row(children:[Expanded(child: TextField(controller: vjC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'VJ Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))), const SizedBox(width:8), Expanded(child: TextField(controller: genreC, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText:'Genre', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))))]),
            const SizedBox(height:10),
            TextField(controller: posterC, maxLines:4, style: const TextStyle(color: Colors.white, fontSize:10), decoration: InputDecoration(labelText:'Poster Base64 (optional)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height:20),
            SizedBox(width:double.infinity, height:50, child: ElevatedButton(onPressed: loading?null:upload, style: ElevatedButton.styleFrom(backgroundColor: kBlue), child: loading?const IPhoneLoader():const Text('UPLOAD MOVIE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          ],
        ),
      ),
    );
  }
}
