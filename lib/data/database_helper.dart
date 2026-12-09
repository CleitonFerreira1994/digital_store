import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/pedido.dart';
import '../models/produto.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('digitalstore.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produtos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        categoria TEXT NOT NULL,
        preco REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pedidos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produtoId INTEGER NOT NULL,
        cliente TEXT NOT NULL,
        quantidade INTEGER NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY (produtoId) REFERENCES produtos (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<int> inserirProduto(Produto produto) async {
    final db = await database;
    return await db.insert('produtos', produto.toMap());
  }

  Future<List<Produto>> listarProdutos() async {
    final db = await database;
    final maps = await db.query('produtos', orderBy: 'id DESC');
    return maps.map((m) => Produto.fromMap(m)).toList();
  }

  Future<Produto?> buscarProdutoPorId(int id) async {
    final db = await database;
    final maps = await db.query('produtos', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Produto.fromMap(maps.first);
  }

  Future<int> atualizarProduto(Produto produto) async {
    final db = await database;
    return await db.update(
      'produtos',
      produto.toMap(),
      where: 'id = ?',
      whereArgs: [produto.id],
    );
  }

  Future<int> excluirProduto(int id) async {
    final db = await database;
    return await db.delete('produtos', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> inserirPedido(Pedido pedido) async {
    final db = await database;
    return await db.insert('pedidos', pedido.toMap());
  }

  Future<List<Pedido>> listarTodosPedidos() async {
    final db = await database;
    final maps = await db.query('pedidos', orderBy: 'id DESC');
    return maps.map((m) => Pedido.fromMap(m)).toList();
  }

  Future<List<Pedido>> listarPedidosPorProduto(int produtoId) async {
    final db = await database;
    final maps = await db.query(
      'pedidos',
      where: 'produtoId = ?',
      whereArgs: [produtoId],
      orderBy: 'id DESC',
    );
    return maps.map((m) => Pedido.fromMap(m)).toList();
  }

  Future<int> atualizarPedido(Pedido pedido) async {
    final db = await database;
    return await db.update(
      'pedidos',
      pedido.toMap(),
      where: 'id = ?',
      whereArgs: [pedido.id],
    );
  }

  Future<int> excluirPedido(int id) async {
    final db = await database;
    return await db.delete('pedidos', where: 'id = ?', whereArgs: [id]);
  }
}
