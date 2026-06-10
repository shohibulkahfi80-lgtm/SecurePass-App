import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tubes/screens/brangkas_sandi_screen.dart';
import 'package:tubes/screens/cek_kemanan_screen.dart';
import 'package:tubes/screens/buat_sandi_screen.dart';
import 'package:tubes/screens/pengaturan_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final namaUser = user?.displayName?.split(' ').first ?? 'Pengguna';

    return Scaffold(
      backgroundColor: Colors.grey[100],
      
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: const BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat Datang,',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        namaUser,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  // Avatar User 
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: const Color.fromRGBO(255, 255, 255, 0.239),
                    child: Text(
                      namaUser[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Menu Utama',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            
            Expanded(
              child: GridView.count(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                crossAxisCount: 2, 
                crossAxisSpacing: 16, 
                mainAxisSpacing: 16, 
                children: [
                  
                  // Kotak 1: Password Manager
                  _buildMenuCard(
                    context,
                    title: 'Brankas\nSandi',
                    icon: Icons.folder_special,
                    color: Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BrankasSandiScreen(),
                        ),
                      );
                    },
                  ),

                  // Kotak 2: Buat Password
                  _buildMenuCard(
                    context,
                    title: 'Buat\nPassword',
                    icon: Icons.password,
                    color: Colors.green,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BuatSandiScreen(),
                        ),
                      );
                    },
                  ),

                  // Kotak 3: Cek Keamanan (API Pwned)
                  _buildMenuCard(
                    context,
                    title: 'Cek\nKeamanan',
                    icon: Icons.security,
                    color: Colors.redAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CekKeamananScreen(),
                        ),
                      );
                    },
                  ),


                  // Kotak 4: Pengaturan & Logout
                  _buildMenuCard(
                    context,
                    title: 'Pengaturan\nAkun',
                    icon: Icons.settings,
                    color: Colors.blueGrey,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PengaturanScreen(),
                        ),
                      );
                    },
                  ),
                  
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildMenuCard(BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      child: InkWell( 
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  height: 1.2, 
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}