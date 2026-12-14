import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const TreasureHuntApp());
}

class TreasureHuntApp extends StatelessWidget {
  const TreasureHuntApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Treasure Hunt',
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.redAccent,
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          foregroundColor: Colors.redAccent,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent[700],
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
        ),
        colorScheme: ColorScheme.dark(
          primary: Colors.redAccent[700]!,
          secondary: Colors.red,
          surface: const Color(0xFF1E1E1E),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

// --- SCREEN 1: LOGIN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isAdmin = false;
  final _idController = TextEditingController();
  final _passController = TextEditingController();

  Future<void> _handleLogin() async {
    String id = _idController.text.trim();
    String pass = _passController.text.trim();

    if (isAdmin) {
      try {
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: id,
          password: pass,
        );
        final token = await credential.user?.getIdTokenResult(true);

        if (token?.claims?['admin'] != true) {
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ADMIN ACCESS REQUIRED')),
          );
          return;
        }

        Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboard()));
      } on FirebaseAuthException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ACCESS DENIED', style: TextStyle(color: Colors.red))),
        );
      }
    } else {
      try {
        final doc = await FirebaseFirestore.instance.collection('teams').doc(id).get();
        if (doc.exists && doc.data()?['password'] == pass) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ParticipantDashboard(teamId: id)));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('INVALID TEAM CREDENTIALS')));
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('System Error: $e')));
      }
    }
  }

  Future<void> _createDemoTeams(String teamPassword) async {
    for (int i = 1; i <= 10; i++) {
      String teamName = "team${i.toString().padLeft(2, '0')}";
      await FirebaseFirestore.instance.collection('teams').doc(teamName).set({
        'password': teamPassword,
        'score': 0,
        'scanned_riddles': []
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('TEAMS GENERATED: Teams 01-10')));
  }

  void _promptCreateDemoTeams() {
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('GENERATE DEMO TEAMS', style: TextStyle(color: Colors.redAccent)),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Team password',
            labelStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              final password = passwordController.text.trim();
              if (password.isEmpty) return;
              Navigator.pop(dialogContext);
              _createDemoTeams(password);
            },
            child: const Text('GENERATE', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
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
            colors: [Colors.black, Color(0xFF2B0000)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.map_outlined, size: 90, color: Colors.redAccent),
                const SizedBox(height: 10),
                Text(
                  "TREASURE\nHUNT",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Colors.redAccent[700],
                    letterSpacing: 4,
                    height: 1.0,
                    shadows: [Shadow(color: Colors.red.withOpacity(0.5), blurRadius: 15)]
                  ),
                ),
                const SizedBox(height: 50),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10)]
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text("ADMIN LOGIN", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        value: isAdmin,
                        activeColor: Colors.redAccent,
                        onChanged: (val) => setState(() => isAdmin = val),
                      ),
                      const Divider(color: Colors.grey),
                      TextField(
                        controller: _idController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                        labelText: isAdmin ? "ADMIN EMAIL" : "TEAM ID",
                          labelStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.person, color: Colors.redAccent),
                          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.redAccent)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passController,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: "PASSWORD",
                          labelStyle: TextStyle(color: Colors.grey),
                          prefixIcon: Icon(Icons.lock, color: Colors.redAccent),
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.redAccent)),
                        ),
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _handleLogin, 
                          child: const Text("ENTER GAME")
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (!isAdmin) 
                  TextButton(
                    onPressed: _promptCreateDemoTeams, 
                    child: Text("GENERATE DEMO TEAMS", style: TextStyle(color: Colors.red[200]))
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- SCREEN 2: ADMIN DASHBOARD ---
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  Widget _buildRiddlesTab() {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.redAccent,
        onPressed: () => _addNewRiddle(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance.collection('riddles').orderBy('order').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
          
          return ListView(
            padding: const EdgeInsets.all(10),
            children: snapshot.data!.docs.map((doc) {
              final data = doc.data();
              return Card(
                color: const Color(0xFF1E1E1E),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
                  borderRadius: BorderRadius.circular(8)
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.redAccent.withOpacity(0.2),
                    child: Text("${data['order']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                  ),
                  title: Text(data['riddle_text'], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("${data['points']} PTS", style: const TextStyle(color: Colors.grey)),
                      if (data['url'] != null && data['url'].isNotEmpty)
                         Text("Link: ${data['url']}", style: const TextStyle(color: Colors.blue, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.qr_code, color: Colors.white70),
                        onPressed: () => _showQR(data['id'], data['order']),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => FirebaseFirestore.instance.collection('riddles').doc(doc.id).delete(),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildScoreboardTab() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('teams').orderBy('score', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.redAccent));

        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data = snapshot.data!.docs[index].data();
            String teamId = snapshot.data!.docs[index].id;
            
            Color borderColor = Colors.transparent;
            if (index == 0) borderColor = const Color(0xFFFFD700);
            if (index == 1) borderColor = const Color(0xFFC0C0C0);
            if (index == 2) borderColor = const Color(0xFFCD7F32);

            return Card(
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: borderColor, width: index < 3 ? 2 : 0),
                borderRadius: BorderRadius.circular(8)
              ),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Text(
                  "#${index + 1}",
                  style: TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold, 
                    color: index < 3 ? borderColor : Colors.grey
                  ),
                ),
                title: Text(teamId.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "${data['score']} pts",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.redAccent),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.grey),
                      onPressed: () => _confirmReset(context, teamId),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmReset(BuildContext context, String teamId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("RESET SCORE?", style: TextStyle(color: Colors.redAccent)),
        content: Text("Are you sure you want to reset $teamId to 0 points?", style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('teams').doc(teamId).update({
                'score': 0,
                'scanned_riddles': []
              });
              Navigator.pop(context);
            }, 
            child: const Text("RESET", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );
  }

  void _addNewRiddle(BuildContext context) {
    final txt = TextEditingController();
    final pts = TextEditingController();
    final ord = TextEditingController();
    final urlCtrl = TextEditingController(); 
    File? selectedImage;
    bool isUploading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            title: const Text("NEW RIDDLE", style: TextStyle(color: Colors.redAccent)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: txt, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Riddle Text", labelStyle: TextStyle(color: Colors.grey))),
                  TextField(controller: pts, style: const TextStyle(color: Colors.white), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Points", labelStyle: TextStyle(color: Colors.grey))),
                  TextField(controller: ord, style: const TextStyle(color: Colors.white), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Order #", labelStyle: TextStyle(color: Colors.grey))),
                  TextField(controller: urlCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Link URL (Optional)", labelStyle: TextStyle(color: Colors.grey), hintText: "https://...")),
                  const SizedBox(height: 20),
                  
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                      if (pickedFile != null) {
                        setState(() => selectedImage = File(pickedFile.path));
                      }
                    },
                    child: Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[900],
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8)
                      ),
                      child: selectedImage == null 
                        ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate, color: Colors.grey), Text("Add Image (Optional)", style: TextStyle(color: Colors.grey))])
                        : Image.file(selectedImage!, fit: BoxFit.cover),
                    ),
                  ),
                  if (isUploading) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: Colors.redAccent)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isUploading ? null : () async {
                  setState(() => isUploading = true);
                  final id = const Uuid().v4();
                  String? imageUrl;
                  if (selectedImage != null) {
                    try {
                      final ref = FirebaseStorage.instance.ref().child('riddle_images').child('$id.jpg');
                      await ref.putFile(selectedImage!);
                      imageUrl = await ref.getDownloadURL();
                    } catch (e) {
                      print("Upload Error: $e");
                    }
                  }
                  await FirebaseFirestore.instance.collection('riddles').doc(id).set({
                    'id': id,
                    'riddle_text': txt.text,
                    'points': int.tryParse(pts.text) ?? 10,
                    'order': int.tryParse(ord.text) ?? 1,
                    'image_url': imageUrl,
                    'url': urlCtrl.text.trim(),
                  });
                  Navigator.pop(ctx);
                },
                child: const Text("SAVE", style: TextStyle(color: Colors.redAccent)),
              )
            ],
          );
        }
      ),
    );
  }

  void _showQR(String data, int order) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        child: Container(
          padding: const EdgeInsets.all(20),
          height: 300, 
          child: Column(
            children: [
              Text("RIDDLE #$order", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 20),
              QrImageView(data: data, size: 200),
              const Spacer(),
              const Text("Scan to Solve", style: TextStyle(color: Colors.black)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_selectedIndex == 0 ? "RIDDLES" : "LIVE SCOREBOARD")),
      body: _selectedIndex == 0 ? _buildRiddlesTab() : _buildScoreboardTab(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1E1E1E),
        selectedItemColor: Colors.redAccent,
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: "Riddles"),
          BottomNavigationBarItem(icon: Icon(Icons.leaderboard), label: "Scores"),
        ],
      ),
    );
  }
}

// --- SCREEN 3: PARTICIPANT DASHBOARD ---
class ParticipantDashboard extends StatelessWidget {
  final String teamId;
  const ParticipantDashboard({super.key, required this.teamId});

  // --- UPDATED URL LAUNCHER LOGIC ---
  Future<void> _launchURL(BuildContext context, String url) async {
    String cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return;
    
    // Automatically add https if missing
    if (!cleanUrl.startsWith('http')) {
      cleanUrl = 'https://$cleanUrl';
    }
    
    final Uri uri = Uri.parse(cleanUrl);
    
    try {
      // Force open in external browser (Chrome/Safari)
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw "Could not launch";
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open link. Check the URL.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("TEAM: $teamId")),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance.collection('teams').doc(teamId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
          var data = snapshot.data!.data() as Map<String, dynamic>;
          List<dynamic> scanned = data['scanned_riddles'] ?? [];
          
          return StreamBuilder(
            stream: FirebaseFirestore.instance.collection('riddles').snapshots(),
            builder: (ctx, riddleSnap) {
              if(!riddleSnap.hasData) return const SizedBox();
              
              int totalRiddles = riddleSnap.data!.docs.length;
              bool isFinished = scanned.length >= totalRiddles && totalRiddles > 0;
              
              String currentRiddleText = "Scan your first clue to begin!";
              String? currentRiddleImage;
              String? currentRiddleUrl;

              if (scanned.isNotEmpty) {
                 String lastId = scanned.last;
                 try {
                   var rDoc = riddleSnap.data!.docs.firstWhere((element) => element['id'] == lastId);
                   currentRiddleText = rDoc['riddle_text'];
                   if (rDoc.data().containsKey('image_url')) currentRiddleImage = rDoc['image_url'];
                   if (rDoc.data().containsKey('url')) currentRiddleUrl = rDoc['url'];
                 } catch (e) {
                   currentRiddleText = "Clue found! Scan next.";
                 }
              }

              if (isFinished) {
                return _buildWinScreen(data['score']);
              }

              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      border: Border(bottom: BorderSide(color: Colors.redAccent.withOpacity(0.5), width: 2)),
                    ),
                    child: Column(
                      children: [
                        const Text("CURRENT SCORE", style: TextStyle(color: Colors.grey, letterSpacing: 2)),
                        Text("${data['score']}", style: const TextStyle(fontSize: 60, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("CURRENT CLUE:", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.1),
                              border: Border.all(color: Colors.redAccent),
                              borderRadius: BorderRadius.circular(10)
                            ),
                            child: Column(
                              children: [
                                if (currentRiddleImage != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 20),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(currentRiddleImage, height: 200, fit: BoxFit.cover),
                                    ),
                                  ),
                                Text(
                                  currentRiddleText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                                // LINK BUTTON
                                if (currentRiddleUrl != null && currentRiddleUrl.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                                    icon: const Icon(Icons.link),
                                    label: const Text("OPEN INTEL LINK"),
                                    onPressed: () => _launchURL(context, currentRiddleUrl!),
                                  )
                                ]
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(30),
                    child: SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.camera_alt),
                        label: const Text("SCAN NEXT CLUE"),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ScannerScreen(teamId: teamId)));
                        },
                      ),
                    ),
                  )
                ],
              );
            }
          );
        },
      ),
    );
  }

  Widget _buildWinScreen(int score) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events, size: 100, color: Colors.amber),
          const SizedBox(height: 20),
          Text("MISSION ACCOMPLISHED!", 
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.redAccent[700])
          ),
          const SizedBox(height: 10),
          const Text("You have found all the treasure.", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 30),
          Text("FINAL SCORE: $score", style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
    );
  }
}

// --- SCREEN 4: SCANNER ---
class ScannerScreen extends StatefulWidget {
  final String teamId;
  const ScannerScreen({super.key, required this.teamId});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool isProcessing = false;

  void _onDetect(BarcodeCapture capture) async {
    if (isProcessing) return;
    if (capture.barcodes.isEmpty) return;
    
    final String? code = capture.barcodes.first.rawValue;
    if (code == null) return;

    setState(() => isProcessing = true);
    
    int targetContract = 0;

    try {
      final db = FirebaseFirestore.instance;
      final teamRef = db.collection('teams').doc(widget.teamId);
      final riddleRef = db.collection('riddles').doc(code);

      String status = await db.runTransaction((transaction) async {
        final riddleSnap = await transaction.get(riddleRef);
        final teamSnap = await transaction.get(teamRef);

        if (!riddleSnap.exists) throw "Invalid QR";

        List<dynamic> scanned = teamSnap.get('scanned_riddles') ?? [];
        int riddleOrder = riddleSnap.get('order');
        int requiredOrder = scanned.length + 1;
        
        targetContract = requiredOrder;

        if (scanned.contains(code)) return "ALREADY_SCANNED";
        
        if (riddleOrder != requiredOrder) {
          if (riddleOrder > requiredOrder) return "SKIP_ERROR";
          return "OLD_RIDDLE";
        }

        int points = riddleSnap.get('points');
        int currentScore = teamSnap.get('score');

        transaction.update(teamRef, {
          'score': currentScore + points,
          'scanned_riddles': FieldValue.arrayUnion([code])
        });

        return "SUCCESS";
      });

      if (!mounted) return;

      if (status == "SUCCESS") {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("CLUE DECODED!", style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ));
      } else if (status == "ALREADY_SCANNED") {
        _showDialog("DUPLICATE", "You already found this treasure.", false);
      } else if (status == "SKIP_ERROR") {
        _showDialog("WRONG CLUE", "You must find Riddle #$targetContract first!", false);
      } else if (status == "OLD_RIDDLE") {
         _showDialog("TOO LATE", "This riddle is already solved.", false);
      }

    } catch (e) {
       _showDialog("ERROR", "Not a valid Treasure Hunt code", false);
    }
  }

  void _showDialog(String title, String msg, bool success) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(title, style: TextStyle(color: success ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); 
              Navigator.pop(context); 
            },
            child: const Text("OK", style: TextStyle(color: Colors.redAccent)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("SCANNING CLUE...")),
      body: MobileScanner(onDetect: _onDetect),
    );
  }
}
