import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  // SINGLETON
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // GETTER DATABASE
  Future<Database> get database async {
    if (_database != null) {
      await _seedProdukAwal(_database!);
      return _database!;
    }

    _database = await _initDB('smartkasir.db');
    await _seedProdukAwal(_database!);

    return _database!;
  }

  // INISIALISASI DATABASE
  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;

      return await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: _createDB,
          onUpgrade: _onUpgradeDB,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);

      return await openDatabase(
        path,
        version: 4,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }
  }

  // ==========================================
  // SEEDER PRODUK AWAL
  // ==========================================

  Future<void> _seedProdukAwal(Database db) async {
    try {
      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM produk'),
          ) ??
          0;

      if (count == 0) {
        for (final produk in produkAwalSQLite) {
          await db.insert('produk', produk.toMap());
        }
      }
    } catch (_) {
      // Mengabaikan jika tabel produk belum terbentuk.
    }
  }

  // ==========================================
  // MEMBUAT DATABASE BARU VERSI 4
  // ==========================================

  Future _createDB(Database db, int version) async {
    // 1. TABEL PRODUK
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    // 2. TABEL KARYAWAN
    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    // 3. TABEL PELANGGAN
    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT UNIQUE NOT NULL,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    // 4. TABEL TRANSAKSI INDUK
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');

    // 5. TABEL DETAIL TRANSAKSI
    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi (id) ON DELETE CASCADE
      )
    ''');

    // MEMPERTAHANKAN DATA PRODUK AWAL
    await _seedProdukAwal(db);

    // DATA KARYAWAN DEFAULT
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Ahmad Kasir', '1234', 'Kasir')
    ''');

    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Siti Supervisor', '8888', 'Manajer')
    ''');

    // DATA PELANGGAN DEFAULT
    await db.rawInsert('''
      INSERT INTO pelanggan (
        kode_pelanggan,
        nama_pelanggan,
        nomor_wa,
        alamat,
        latitude,
        longitude,
        created_at
      )
      VALUES (
        'CUST-001',
        'Warung Bu Siti',
        '081234567890',
        'Jl. Hasan Basri No. 12, Banjarmasin',
        -3.298280,
        114.588820,
        '2026-11-01 09:00:00'
      )
    ''');

    await db.rawInsert('''
      INSERT INTO pelanggan (
        kode_pelanggan,
        nama_pelanggan,
        nomor_wa,
        alamat,
        latitude,
        longitude,
        created_at
      )
      VALUES (
        'CUST-002',
        'Budi Santoso',
        '085712345678',
        'Jl. Kayu Tangi II No. 45, Banjarmasin',
        -3.295410,
        114.582150,
        '2026-11-02 10:30:00'
      )
    ''');

    // TRANSAKSI CONTOH
    await _seedTransaksiAwal(db);
  }

  // ==========================================
  // SEEDING TRANSAKSI AWAL
  // ==========================================

  Future<void> _seedTransaksiAwal(Database db) async {
    try {
      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM transaksi'),
          ) ??
          0;

      if (count > 0) return;

      final now = DateTime.now();
      final tglStr = now.toIso8601String();

      final dateCode =
          '${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';

      // TRANSAKSI PERTAMA
      final idT1 = await db.rawInsert('''
        INSERT INTO transaksi (
          nomor_faktur,
          tanggal_transaksi,
          id_karyawan,
          id_pelanggan,
          total_item,
          total_belanja,
          nominal_bayar,
          nominal_kembali,
          metode_pembayaran,
          status_transaksi
        )
        VALUES (
          'INV-$dateCode-001',
          '$tglStr',
          1,
          1,
          2,
          33000,
          50000,
          17000,
          'TUNAI',
          'SELESAI'
        )
      ''');

      await db.rawInsert('''
        INSERT INTO detail_transaksi (
          id_transaksi,
          id_produk,
          nama_produk,
          harga_satuan,
          jumlah_qty,
          subtotal
        )
        VALUES (
          $idT1,
          1,
          'Kopi Susu Gula Aren 250ml',
          18000,
          1,
          18000
        )
      ''');

      await db.rawInsert('''
        INSERT INTO detail_transaksi (
          id_transaksi,
          id_produk,
          nama_produk,
          harga_satuan,
          jumlah_qty,
          subtotal
        )
        VALUES (
          $idT1,
          2,
          'Roti Bakar Cokelat Keju',
          15000,
          1,
          15000
        )
      ''');

      // TRANSAKSI KEDUA
      final idT2 = await db.rawInsert('''
        INSERT INTO transaksi (
          nomor_faktur,
          tanggal_transaksi,
          id_karyawan,
          id_pelanggan,
          total_item,
          total_belanja,
          nominal_bayar,
          nominal_kembali,
          metode_pembayaran,
          status_transaksi
        )
        VALUES (
          'INV-$dateCode-002',
          '$tglStr',
          1,
          2,
          3,
          29000,
          30000,
          1000,
          'TUNAI',
          'SELESAI'
        )
      ''');

      await db.rawInsert('''
        INSERT INTO detail_transaksi (
          id_transaksi,
          id_produk,
          nama_produk,
          harga_satuan,
          jumlah_qty,
          subtotal
        )
        VALUES (
          $idT2,
          4,
          'Air Mineral 600ml',
          5000,
          1,
          5000
        )
      ''');

      await db.rawInsert('''
        INSERT INTO detail_transaksi (
          id_transaksi,
          id_produk,
          nama_produk,
          harga_satuan,
          jumlah_qty,
          subtotal
        )
        VALUES (
          $idT2,
          5,
          'Keripik Kentang Balado 100g',
          12000,
          2,
          24000
        )
      ''');
    } catch (e) {
      debugPrint('Gagal membuat transaksi awal: $e');
    }
  }

  // ==========================================
  // MIGRASI DATABASE VERSI 1 SAMPAI 4
  // ==========================================

  Future _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    // PASTIKAN TABEL PRODUK TERSEDIA
    await db.execute('''
      CREATE TABLE IF NOT EXISTS produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await _seedProdukAwal(db);

    // MIGRASI VERSI 1 KE 2
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS karyawan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_karyawan TEXT NOT NULL,
          pin TEXT NOT NULL,
          peran TEXT NOT NULL
        )
      ''');

      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM karyawan'),
          ) ??
          0;

      if (count == 0) {
        await db.rawInsert('''
          INSERT INTO karyawan (nama_karyawan, pin, peran)
          VALUES ('Ahmad Kasir', '1234', 'Kasir')
        ''');

        await db.rawInsert('''
          INSERT INTO karyawan (nama_karyawan, pin, peran)
          VALUES ('Siti Supervisor', '8888', 'Manajer')
        ''');
      }
    }

    // MIGRASI VERSI 2 KE 3
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS pelanggan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          kode_pelanggan TEXT UNIQUE NOT NULL,
          nama_pelanggan TEXT NOT NULL,
          nomor_wa TEXT NOT NULL,
          alamat TEXT NOT NULL,
          latitude REAL,
          longitude REAL,
          created_at TEXT NOT NULL
        )
      ''');

      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
          ) ??
          0;

      if (count == 0) {
        await db.rawInsert('''
          INSERT INTO pelanggan (
            kode_pelanggan,
            nama_pelanggan,
            nomor_wa,
            alamat,
            latitude,
            longitude,
            created_at
          )
          VALUES (
            'CUST-001',
            'Warung Bu Siti',
            '081234567890',
            'Jl. Hasan Basri No. 12, Banjarmasin',
            -3.298280,
            114.588820,
            '2026-11-01 09:00:00'
          )
        ''');

        await db.rawInsert('''
          INSERT INTO pelanggan (
            kode_pelanggan,
            nama_pelanggan,
            nomor_wa,
            alamat,
            latitude,
            longitude,
            created_at
          )
          VALUES (
            'CUST-002',
            'Budi Santoso',
            '085712345678',
            'Jl. Kayu Tangi II No. 45, Banjarmasin',
            -3.295410,
            114.582150,
            '2026-11-02 10:30:00'
          )
        ''');
      }
    }

    // MIGRASI VERSI 3 KE 4
    if (oldVersion < 4) {
      // TABEL TRANSAKSI
      await db.execute('''
        CREATE TABLE IF NOT EXISTS transaksi (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nomor_faktur TEXT UNIQUE NOT NULL,
          tanggal_transaksi TEXT NOT NULL,
          id_karyawan INTEGER NOT NULL,
          id_pelanggan INTEGER,
          total_item INTEGER NOT NULL,
          total_belanja REAL NOT NULL,
          nominal_bayar REAL NOT NULL,
          nominal_kembali REAL NOT NULL,
          metode_pembayaran TEXT NOT NULL,
          status_transaksi TEXT DEFAULT 'SELESAI'
        )
      ''');

      // TABEL DETAIL TRANSAKSI
      await db.execute('''
        CREATE TABLE IF NOT EXISTS detail_transaksi (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          id_transaksi INTEGER NOT NULL,
          id_produk INTEGER NOT NULL,
          nama_produk TEXT NOT NULL,
          harga_satuan REAL NOT NULL,
          jumlah_qty INTEGER NOT NULL,
          subtotal REAL NOT NULL,
          FOREIGN KEY (id_transaksi)
            REFERENCES transaksi (id) ON DELETE CASCADE
        )
      ''');

      await _seedTransaksiAwal(db);
    }
  }

  // ==========================================
  // METODE TRANSAKSI POS (MODUL M14)
  // ==========================================

  // MENYIMPAN TRANSAKSI SECARA ATOMIK (ACID)
  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await instance.database;

    return await db.transaction<int>((txn) async {
      if (details.isEmpty) {
        throw Exception('Keranjang transaksi masih kosong.');
      }

      // VALIDASI STOK SEBELUM MENYIMPAN
      for (final item in details) {
        final result = await txn.query(
          'produk',
          columns: ['stok'],
          where: 'id = ?',
          whereArgs: [item.idProduk],
        );

        if (result.isEmpty) {
          throw Exception('Produk ${item.namaProduk} tidak ditemukan.');
        }

        final stok = result.first['stok'] as int;

        if (stok < item.jumlahQty) {
          throw Exception('Stok ${item.namaProduk} tidak mencukupi.');
        }

        if (item.jumlahQty <= 0) {
          throw Exception('Jumlah produk harus lebih dari nol.');
        }
      }

      // 1. SIMPAN TRANSAKSI INDUK
      final idTransaksi = await txn.insert('transaksi', transaksi.toMap());

      // 2. SIMPAN DETAIL DAN POTONG STOK
      for (final item in details) {
        final detailWithId = DetailTransaksi(
          idTransaksi: idTransaksi,
          idProduk: item.idProduk,
          namaProduk: item.namaProduk,
          hargaSatuan: item.hargaSatuan,
          jumlahQty: item.jumlahQty,
          subtotal: item.subtotal,
        );

        await txn.insert('detail_transaksi', detailWithId.toMap());

        // PEMOTONGAN STOK OTOMATIS
        final affectedRows = await txn.rawUpdate(
          '''
          UPDATE produk
          SET stok = stok - ?
          WHERE id = ? AND stok >= ?
          ''',
          [item.jumlahQty, item.idProduk, item.jumlahQty],
        );

        if (affectedRows != 1) {
          throw Exception('Gagal memperbarui stok ${item.namaProduk}.');
        }
      }

      return idTransaksi;
    });
  }

  // MENGAMBIL SELURUH RIWAYAT TRANSAKSI
  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await instance.database;

    final result = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k
        ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p
        ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');

    return result.map((json) => Transaksi.fromMap(json)).toList();
  }

  // MENGAMBIL DETAIL TRANSAKSI BERDASARKAN ID
  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await instance.database;

    final result = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );

    return result.map((json) => DetailTransaksi.fromMap(json)).toList();
  }

  // RINGKASAN OMZET HARI INI
  Future<Map<String, dynamic>> getRingkasanOmzetHariIni() async {
    final db = await instance.database;

    final now = DateTime.now();

    final todayPrefix =
        '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
      AND status_transaksi = 'SELESAI'
    ''',
      ['$todayPrefix%'],
    );

    if (result.isNotEmpty) {
      return {
        'total_omzet': (result[0]['total_omzet'] as num).toDouble(),
        'total_transaksi': result[0]['total_transaksi'] as int,
        'total_item_terjual': result[0]['total_item_terjual'] as int,
      };
    }

    return {'total_omzet': 0.0, 'total_transaksi': 0, 'total_item_terjual': 0};
  }

  // [BARU MINGGU 15]: Analitik produk terlaris dari detail transaksi
  Future<List<Map<String, dynamic>>> getTopProdukTerlaris({
    int limit = 5,
  }) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      '''
      SELECT
        id_produk,
        nama_produk,
        COALESCE(SUM(jumlah_qty), 0) AS total_qty,
        COALESCE(SUM(subtotal), 0) AS total_omzet
      FROM detail_transaksi
      GROUP BY id_produk, nama_produk
      ORDER BY total_qty DESC, total_omzet DESC
      LIMIT ?
      ''',
      [limit],
    );
    return result;
  }

  // GENERATE NOMOR FAKTUR OTOMATIS
  Future<String> generateNomorFaktur() async {
    final db = await instance.database;

    final now = DateTime.now();

    final dateCode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count_today
      FROM transaksi
      WHERE nomor_faktur LIKE ?
    ''',
      ['INV-$dateCode-%'],
    );

    final count = (result[0]['count_today'] as int? ?? 0) + 1;

    final counterStr = count.toString().padLeft(3, '0');

    return 'INV-$dateCode-$counterStr';
  }

  // ==========================================
  // CRUD TABEL PRODUK (MINGGU 11)
  // ==========================================

  Future<int> insertProduk(Produk produk) async {
    final db = await instance.database;
    return await db.insert('produk', produk.toMap());
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;

    final result = await db.query('produk', orderBy: 'id DESC');

    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    final db = await instance.database;

    if (kategori == 'Semua') {
      return await getAllProduk();
    }

    final result = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'id DESC',
    );

    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await instance.database;

    final result = await db.query(
      'produk',
      where: 'nama_produk LIKE ? OR kode_produk LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );

    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;

    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await instance.database;

    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countProduk() async {
    final db = await instance.database;

    final result = await db.rawQuery('SELECT COUNT(*) as total FROM produk');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==========================================
  // CRUD TABEL KARYAWAN (MINGGU 12)
  // ==========================================

  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await instance.database;

    return await db.insert('karyawan', karyawan.toMap());
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await instance.database;

    final result = await db.query('karyawan', orderBy: 'id ASC');

    return result.map((json) => Karyawan.fromMap(json)).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await instance.database;

    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await instance.database;

    return await db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // CRUD TABEL PELANGGAN (MINGGU 13)
  // ==========================================

  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;

    return await db.insert('pelanggan', pelanggan.toMap());
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;

    final result = await db.query('pelanggan', orderBy: 'id DESC');

    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await instance.database;

    final result = await db.query(
      'pelanggan',
      where:
          'nama_pelanggan LIKE ? OR nomor_wa LIKE ? OR kode_pelanggan LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );

    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;

    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;

    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await instance.database;

    final result = await db.rawQuery('SELECT COUNT(*) as total FROM pelanggan');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Alias sesuai nama metode pada panduan
  Future<int> getJumlahPelanggan() async {
    return await countPelanggan();
  }
}
