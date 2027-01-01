// import 'package:path/path.dart';
// import 'package:sqflite/sqflite.dart';
//
// class DatabaseHelper {
//   // Singleton pattern
//   static final DatabaseHelper instance = DatabaseHelper._privateConstructor();
//   static Database? _database;
//
//   DatabaseHelper._privateConstructor();
//
//   // Table and column names
//   static const String tableItems = 'items';
//   static const String columnId = 'id';
//   static const String columnTitle = 'title';
//   static const String columnDescription = 'description';
//   static const String columnCreatedAt = 'createdAt';
//
//   Future<Database> get database async {
//     if (_database != null) return _database!;
//     _database = await _initDatabase();
//     return _database!;
//   }
//
//   Future<Database> _initDatabase() async {
//     final path = join(await getDatabasesPath(), 'my_database.db');
//     return openDatabase(
//       path,
//       version: 1,
//       onCreate: _createDatabase,
//     );
//   }
//
//   Future<void> _createDatabase(Database db, int version) async {
//     await db.execute(
//         """CREATE TABLE if not EXISTS history (TID INTEGER PRIMARY KEY AUTOINCREMENT,id TEXT, name text, media_type text, img text, overview text)""");
//     await db.execute(
//         """CREATE TABLE if not EXISTS cart (TID INTEGER PRIMARY KEY AUTOINCREMENT,id TEXT, name text, media_type text, img text, overview text)""");
//   }
//
//   // CRUD Operations
//   Future<T> runTransaction<T>(
//       Future<T> Function(Transaction txn) action) async {
//     final db = await instance.database;
//     return await db.transaction<T>(action);
//   }
//
//   // Create
//
//   Future<int> insertItem(String table, id, sts, name, overview, img) async {
//     final db = await instance.database;
//     Map<String, dynamic> item = {};
//     item["id"] = id;
//     item['name'] = name;
//     item['media_type'] = sts;
//     item['img'] = img;
//     item['overview'] = overview;
//     return await db.insert(table, item);
//   }
//
//   // Read All Items
//   Future<List<Map<String, dynamic>>> getAllItems(table) async {
//     final db = await instance.database;
//     return await db.query(table, orderBy: "TID DESC");
//   }
//
//   // Read Single Item
//   Future<Map<String, dynamic>?> getItem(id, sts, table) async {
//     final db = await instance.database;
//     final results = await db.query(
//       table,
//       where: 'id = ? and media_type = ?',
//       whereArgs: [id, sts],
//     );
//     return results.isNotEmpty ? results.first : null;
//   }
//
//   // Update
//   // Future<int> updateItem(table, id, ) async {
//   //   final db = await instance.database;
//   //   return await db.update(
//   //     table,
//   //     'id',
//   //     where: 'id = ?',
//   //     whereArgs: [item[columnId]],
//   //   );
//   // }
//
//   // Delete
//   Future<int> deleteItem(table, id, sts) async {
//     final db = await instance.database;
//     return await db.delete(
//       table,
//       where: 'id = ? and media_type = ?',
//       whereArgs: [id, sts],
//     );
//   }
//
//   // Close database
//   Future<void> close() async {
//     final db = await instance.database;
//     db.close();
//   }
// }
