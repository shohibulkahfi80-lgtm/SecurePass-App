import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/password_model.dart';
import '../services/encryption_service.dart';

class PasswordProvider extends ChangeNotifier {
  List<PasswordModel> _passwords = [];
  bool _isLoading = false;

  List<PasswordModel> get passwords => _passwords;
  bool get isLoading => _isLoading;

  Future<void> fetchPasswords() async {
    _isLoading = true;
    notifyListeners(); 

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('passwords') 
          .where('userId', isEqualTo: user.uid)
          .get();

      _passwords = snapshot.docs.map((doc) {
        return PasswordModel.fromMap(doc.data(), doc.id);
      }).toList();

    } catch (e) {
      debugPrint("Error mengambil data: $e");
    } finally {
      _isLoading = false;
      notifyListeners(); 
    }
  }
  

  // Fungsi DELETE
  Future<void> deletePassword(String id) async {
    try {
      await FirebaseFirestore.instance.collection('passwords').doc(id).delete();
      _passwords.removeWhere((item) => item.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint("Error menghapus data: $e");
    }
  }
}