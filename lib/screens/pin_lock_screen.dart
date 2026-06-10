import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart'; 

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _enteredPin = '';
  String? _pinAsli;
  bool _sedangLoading = true;
  bool _bolehMasuk = false;

  @override
  void initState() {
    super.initState();
    _cekPinTersimpan();
  }

  Future<void> _cekPinTersimpan() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? savedPin = prefs.getString('app_pin');
    
    if (savedPin == null || savedPin.isEmpty) {

      setState(() {
        _bolehMasuk = true;
        _sedangLoading = false;
      });
    } else {

      setState(() {
        _pinAsli = savedPin;
        _sedangLoading = false;
      });
    }
  }


  void _tekanTombol(String angka) {
    if (_enteredPin.length < 6) {
      setState(() {
        _enteredPin += angka;
      });

      if (_enteredPin.length == 6) {
        _validasiPin();
      }
    }
  }


  void _hapusAngka() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  void _validasiPin() async {
    if (_enteredPin == _pinAsli) {

      showDialog(
        context: context,
        barrierDismissible: false, 
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_open, color: Colors.green, size: 60),
              SizedBox(height: 16),
              Text('Akses Diberikan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('Membuka Brankas...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        )
      );

      await Future.delayed(const Duration(seconds: 1)); 
      
      if (mounted) {
        Navigator.pop(context);
        setState(() {
          _bolehMasuk = true; 
        });
      }
    } else {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ PIN Salah! Coba lagi.'), backgroundColor: Colors.red)
      );
      setState(() {
        _enteredPin = '';
      });
    }
  }

  Widget _buildPinDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (index) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index < _enteredPin.length ? Colors.blueAccent : Colors.transparent,
            border: Border.all(color: Colors.blueAccent, width: 2),
          ),
        );
      }),
    );
  }

  Widget _buildNumpadButton(String label, {IconData? icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.05),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, color: Colors.white, size: 28)
              : Text(label, style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.w400)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_sedangLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    if (_bolehMasuk) return const HomeScreen(); 

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            const Icon(Icons.shield_moon, size: 60, color: Colors.blueAccent),
            const SizedBox(height: 16),
            const Text('Masukkan PIN', style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            
            _buildPinDots(),
            
            const Spacer(),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                childAspectRatio: 1.2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                physics: const NeverScrollableScrollPhysics(), // Biar nggak bisa di-scroll
                children: [
                  _buildNumpadButton('1', onTap: () => _tekanTombol('1')),
                  _buildNumpadButton('2', onTap: () => _tekanTombol('2')),
                  _buildNumpadButton('3', onTap: () => _tekanTombol('3')),
                  _buildNumpadButton('4', onTap: () => _tekanTombol('4')),
                  _buildNumpadButton('5', onTap: () => _tekanTombol('5')),
                  _buildNumpadButton('6', onTap: () => _tekanTombol('6')),
                  _buildNumpadButton('7', onTap: () => _tekanTombol('7')),
                  _buildNumpadButton('8', onTap: () => _tekanTombol('8')),
                  _buildNumpadButton('9', onTap: () => _tekanTombol('9')),
                  const SizedBox(),
                  _buildNumpadButton('0', onTap: () => _tekanTombol('0')),
                  _buildNumpadButton('', icon: Icons.backspace_outlined, onTap: _hapusAngka),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}