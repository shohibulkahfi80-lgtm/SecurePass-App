import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart'; 

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _notifGlobalAktif = true;
  String? _savedPin;
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _muatPengaturanNotif();
    _muatPin();
  }

  // FUNGSI NOTIFIKASI
  Future<void> _muatPengaturanNotif() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _notifGlobalAktif = prefs.getBool('notif_global_aktif') ?? true; 
    });
  }

  Future<void> _simpanPengaturanNotif(bool nilai) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_global_aktif', nilai);
    setState(() {
      _notifGlobalAktif = nilai;
    });
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nilai ? '🔔 Notifikasi Diaktifkan' : '🔕 Notifikasi Dimatikan')),
    );
  }

  // FUNGSI PIN KEAMANAN
  Future<void> _muatPin() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedPin = prefs.getString('app_pin');
    });
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Pengaturan'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. BAGIAN PROFIL
          const Text('AKUN SAYA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blueAccent,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(user?.email ?? 'Pengguna Tidak Dikenal', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Aktif & Terlindungi'),
            ),
          ),
          
          const SizedBox(height: 24),

          // 2. BAGIAN PREFERENSI
          const Text('PREFERENSI APLIKASI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                //  NOTIFIKASI GLOBAL
                SwitchListTile(
                  title: const Text('Notifikasi Otomatis'),
                  subtitle: const Text('Peringatkan saya jika sandi bocor.'),
                  activeColor: Colors.blueAccent,
                  value: _notifGlobalAktif,
                  onChanged: _simpanPengaturanNotif,
                ),
                const Divider(height: 1),

                // PENGATURAN KUNCI PIN
                ListTile(
                  leading: const Icon(Icons.password, color: Colors.blueGrey),
                  title: const Text('Kunci PIN Aplikasi'),
                  subtitle: Text(_savedPin == null ? 'Belum Aktif (Ketuk untuk buat)' : 'Aktif (Ketuk untuk hapus/ganti)'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    final pinController = TextEditingController();
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(_savedPin == null ? 'Buat PIN 6 Digit' : 'Ganti / Hapus PIN'),
                        content: TextField(
                          controller: pinController,
                          keyboardType: TextInputType.number,
                          maxLength: 6, 
                          obscureText: true,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 24, letterSpacing: 10),
                          decoration: const InputDecoration(hintText: '000000', counterText: ''),
                        ),
                        actions: [
                          if (_savedPin != null)
                            TextButton(
                              onPressed: () async {
                                SharedPreferences prefs = await SharedPreferences.getInstance();
                                await prefs.remove('app_pin'); 
                                setState(() => _savedPin = null);
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kunci PIN Berhasil Dimatikan!')));
                              },
                              child: const Text('Hapus PIN', style: TextStyle(color: Colors.red)),
                            ),
                          ElevatedButton(
                            onPressed: () async {
                              if (pinController.text.length == 6) { 
                                SharedPreferences prefs = await SharedPreferences.getInstance();
                                await prefs.setString('app_pin', pinController.text); 
                                setState(() => _savedPin = pinController.text);
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN Baru Berhasil Disimpan!')));
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN Harus 6 Digit!'), backgroundColor: Colors.red));
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),

                // TENTANG APLIKASI
                ListTile(
                  leading: const Icon(Icons.info_outline, color: Colors.blueGrey),
                  title: const Text('Tentang Aplikasi'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Brankas Sandi'),
                        content: const Text('Versi 1.0.0\nSebuah sistem manajemen kata sandi terenkripsi dengan fitur deteksi kebocoran otomatis.\n\nDibuat untuk memenuhi Tugas Besar Pemrograman Mobile Shohibul kahfi 😎'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 3. BAGIAN LOGOUT
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Logout dari Aplikasi', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () async {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Konfirmasi Logout'),
                    content: const Text('Apakah Anda yakin ingin keluar dari Brankas Sandi?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Batal', style: TextStyle(color: Colors.grey)),
                      ),
                      ElevatedButton(
                        onPressed: () async {
         
                          Navigator.pop(context);

              
                          await FirebaseAuth.instance.signOut();

                          if (context.mounted) {
     
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                              (Route<dynamic> route) => false,
                            );

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Berhasil keluar.')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                        child: const Text('Keluar', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}