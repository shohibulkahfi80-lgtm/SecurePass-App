import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/account.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  final _secureStorage = const FlutterSecureStorage();

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('password_manager.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        username TEXT NOT NULL
      )
    ''');
  }


  Future<int> createAccount(Account account, String password) async {
    final db = await instance.database;
    final id = await db.insert('accounts', account.toMap());
    
    await _secureStorage.write(key: 'pwd_$id', value: password);
    return id;
  }

  Future<List<Account>> readAllAccounts() async {
    final db = await instance.database;
    final result = await db.query('accounts', orderBy: 'title ASC');
    return result.map((json) => Account.fromMap(json)).toList();
  }

  Future<String?> getPassword(int id) async {
    return await _secureStorage.read(key: 'pwd_$id');
  }

  Future<int> deleteAccount(int id) async {
    final db = await instance.database;
    
    await _secureStorage.delete(key: 'pwd_$id');
    
    return await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }
}