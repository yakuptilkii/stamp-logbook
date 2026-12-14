import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/utils/lookup_sanitizer.dart';
import '../../domain/models/logbook_models.dart';

class DatabaseService {
  Database? _db;
  Future<Database>? _openingDb;
  final String? customPath;

  DatabaseService({this.customPath});

  static bool _ffiInitialized = false;

  static void ensureFfiInitialized() {
    if (_ffiInitialized) return;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    if (_openingDb != null) return _openingDb!;
    _openingDb = _openDatabaseInternal();
    try {
      _db = await _openingDb!;
      return _db!;
    } finally {
      _openingDb = null;
    }
  }

  Future<Database> _openDatabaseInternal() async {
    ensureFfiInitialized();

    final String dbPath;
    if (customPath != null) {
      dbPath = customPath!;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      dbPath = p.join(dir.path, 'logbook_shgm.db');
    }

    return openDatabase(
      dbPath,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        try {
          await db.execute('PRAGMA busy_timeout = 5000');
          await db.execute('PRAGMA temp_store = MEMORY');
          if (dbPath != ':memory:') {
            await db.rawQuery('PRAGMA journal_mode = WAL');
            await db.execute('PRAGMA synchronous = NORMAL');
          }
        } catch (_) {
          // Non-fatal in restricted or in-memory SQLite environments.
        }
      },
      onCreate: (db, version) async {
        await _createV1Schema(db);
        await _createV2Tables(db);
        await _createV4Tables(db);
        await migrateV5ToV6(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await migrateV1ToV2(db);
        }
        if (oldVersion < 3) {
          await migrateV2ToV3(db, wipeB1SampleData: oldVersion == 2);
        }
        if (oldVersion < 4) {
          await migrateV3ToV4(db);
        }
        if (oldVersion < 5) {
          await migrateV4ToV5(db);
        }
        if (oldVersion < 6) {
          await migrateV5ToV6(db);
        }
      },
    );
  }

  Future<void> _createV1Schema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS catalogs (
        kod TEXT PRIMARY KEY,
        surum INTEGER NOT NULL,
        ad TEXT NOT NULL,
        aciklama TEXT NOT NULL,
        aktif_mi INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS chapters (
        id TEXT PRIMARY KEY,
        catalog TEXT NOT NULL,
        ata_no TEXT NOT NULL,
        ad TEXT NOT NULL,
        sira INTEGER NOT NULL,
        section TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id TEXT PRIMARY KEY,
        catalog TEXT NOT NULL,
        chapter_id TEXT NOT NULL,
        no INTEGER NOT NULL,
        aciklama TEXT NOT NULL,
        uzun_mu INTEGER NOT NULL DEFAULT 0,
        ortak_anahtar TEXT NOT NULL,
        is_tipi TEXT NOT NULL DEFAULT 'Inspection',
        pdf_page INTEGER,
        pdf_y_center REAL,
        xlsx_row INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS logbooks (
        id TEXT PRIMARY KEY,
        catalog TEXT NOT NULL,
        olusturma TEXT NOT NULL,
        aktif_mi INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS supervisors (
        id TEXT PRIMARY KEY,
        ad_soyad TEXT NOT NULL,
        son_kullanim TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS entries (
        id TEXT PRIMARY KEY,
        logbook_id TEXT NOT NULL,
        task_id TEXT NOT NULL,
        tarih TEXT NOT NULL,
        location TEXT NOT NULL,
        ac_type TEXT NOT NULL,
        registration TEXT NOT NULL,
        kayit_ref TEXT NOT NULL DEFAULT '',
        supervisor_id TEXT NOT NULL,
        bakim_tipi TEXT NOT NULL DEFAULT 'Line',
        sure_saat REAL,
        aktif_mi INTEGER NOT NULL DEFAULT 1,
        olusturma TEXT NOT NULL,
        guncelleme TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_single_active_entry
      ON entries (logbook_id, task_id)
      WHERE aktif_mi = 1
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_entries_logbook_task
      ON entries (logbook_id, task_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS extra_tasks (
        id TEXT PRIMARY KEY,
        logbook_id TEXT NOT NULL,
        chapter_no TEXT NOT NULL,
        aciklama TEXT NOT NULL,
        tarih TEXT NOT NULL,
        location TEXT NOT NULL,
        ac_type TEXT NOT NULL,
        registration TEXT NOT NULL,
        kayit_ref TEXT NOT NULL DEFAULT '',
        supervisor_id TEXT NOT NULL,
        bakim_tipi TEXT NOT NULL DEFAULT 'Line',
        sure_saat REAL,
        is_tipi TEXT NOT NULL DEFAULT '',
        sira INTEGER NOT NULL,
        olusturma TEXT NOT NULL,
        guncelleme TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS entry_photos (
        id TEXT PRIMARY KEY,
        entry_id TEXT,
        extra_task_id TEXT,
        dosya_yolu TEXT NOT NULL,
        sira INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        ad_soyad TEXT NOT NULL DEFAULT '',
        dogum_tarihi TEXT NOT NULL DEFAULT '',
        lisans_no TEXT NOT NULL DEFAULT '',
        lisans_kategorisi TEXT NOT NULL DEFAULT 'B1.1'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS training_info (
        logbook_id TEXT PRIMARY KEY,
        kurulus TEXT NOT NULL DEFAULT '',
        onay_no TEXT NOT NULL DEFAULT '',
        location TEXT NOT NULL DEFAULT '',
        baslangic_tarihi TEXT NOT NULL DEFAULT '',
        bitis_tarihi TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lookups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tur TEXT NOT NULL,
        deger TEXT NOT NULL,
        son_kullanim TEXT NOT NULL,
        UNIQUE(tur, deger)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS drafts (
        task_key TEXT NOT NULL,
        logbook_id TEXT NOT NULL,
        tarih TEXT NOT NULL,
        location TEXT NOT NULL DEFAULT '',
        ac_type TEXT NOT NULL DEFAULT '',
        registration TEXT NOT NULL DEFAULT '',
        kayit_ref TEXT NOT NULL DEFAULT '',
        supervisor_id TEXT NOT NULL DEFAULT '',
        chapter_no TEXT NOT NULL DEFAULT '',
        extra_description TEXT NOT NULL DEFAULT '',
        bakim_tipi TEXT NOT NULL DEFAULT 'Line',
        sure_saat REAL,
        is_tipi TEXT NOT NULL DEFAULT '',
        photo_paths TEXT NOT NULL DEFAULT '',
        updated_at TEXT NOT NULL,
        PRIMARY KEY (task_key, logbook_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.insert(
      'profile',
      {
        'id': 1,
        'ad_soyad': '',
        'dogum_tarihi': '',
        'lisans_no': '',
        'lisans_kategorisi': 'B1.1',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    final now = DateTime.now().toIso8601String();
    for (final loc in ['IST', 'SAW', 'AYT', 'ESB', 'ADB']) {
      await db.insert(
        'lookups',
        {
          'tur': 'location',
          'deger': loc,
          'son_kullanim': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    for (final ac in [
      'B737-800',
      'A320-200',
      'A321neo',
      'B777-300ER',
      'A330-300',
    ]) {
      await db.insert(
        'lookups',
        {
          'tur': 'tip',
          'deger': ac,
          'son_kullanim': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> _createV2Tables(DatabaseExecutor db) async {
    // Section 7.2: ExperienceItem table + indexes
    await db.execute('''
      CREATE TABLE IF NOT EXISTS experience_items (
        id TEXT PRIMARY KEY,
        ata_chapter TEXT NOT NULL,
        description TEXT NOT NULL,
        date TEXT NOT NULL,
        ac_type TEXT NOT NULL DEFAULT '',
        registration TEXT NOT NULL DEFAULT '',
        supervisor_id TEXT NOT NULL DEFAULT '',
        location TEXT NOT NULL DEFAULT '',
        record_ref TEXT NOT NULL DEFAULT '',
        duration_h REAL,
        maintenance_type TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        source TEXT NOT NULL DEFAULT 'manual',
        logbook_entry_id TEXT UNIQUE,
        logbook_extra_id TEXT UNIQUE,
        scan_fields TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_exp_date ON experience_items (date)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_exp_ata ON experience_items (ata_chapter)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_exp_ac_type ON experience_items (ac_type)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_exp_reg ON experience_items (registration)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_exp_sup ON experience_items (supervisor_id)
    ''');

    // Section 7.2: Unified Photo table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS photos (
        id TEXT PRIMARY KEY,
        owner_type TEXT NOT NULL,
        owner_id TEXT NOT NULL,
        path TEXT NOT NULL,
        sira INTEGER NOT NULL DEFAULT 1,
        from_scan INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_photos_owner ON photos (owner_type, owner_id)
    ''');

    // Section 7.2: AtaChapter table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ata_chapters (
        ata_no TEXT PRIMARY KEY,
        ad TEXT NOT NULL
      )
    ''');
  }

  /// Section 7.3 Migration from v1 to v2:
  /// - Creates new tables without deleting or rewriting any existing Logbook records.
  /// - Migrates `entry_photos` to `photos` with `owner_type`.
  /// - If the existing user already selected a logbook, sets `license_category` and `onboarding_done = 1`.
  static Future<void> migrateV1ToV2(Database db) async {
    final service = DatabaseService();
    await service._createV2Tables(db);

    // 1. Migrate existing entry_photos -> photos
    final oldPhotos = await db.query('entry_photos');
    for (final row in oldPhotos) {
      final id = row['id'] as String;
      final entryId = row['entry_id'] as String?;
      final extraTaskId = row['extra_task_id'] as String?;
      final path = row['dosya_yolu'] as String;
      final sira = (row['sira'] as int?) ?? 1;

      if (entryId != null && entryId.isNotEmpty) {
        await db.insert(
          'photos',
          {
            'id': id,
            'owner_type': 'entry',
            'owner_id': entryId,
            'path': path,
            'sira': sira,
            'from_scan': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      } else if (extraTaskId != null && extraTaskId.isNotEmpty) {
        await db.insert(
          'photos',
          {
            'id': id,
            'owner_type': 'extra_task',
            'owner_id': extraTaskId,
            'path': path,
            'sira': sira,
            'from_scan': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    // 2. Section 3.3 & 7.3: Check if existing user already has an active logbook
    final activeLb = await db.query(
      'logbooks',
      where: 'aktif_mi = 1',
      limit: 1,
    );
    if (activeLb.isNotEmpty) {
      final cat = (activeLb.first['catalog'] as String?) ?? 'B1';
      await db.insert(
        'app_settings',
        {'key': 'license_category', 'value': cat},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await db.insert(
        'app_settings',
        {'key': 'onboarding_done', 'value': '1'},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  /// Section 4.4 Migration from v2 to v3:
  /// - Adds new columns to chapters, tasks, entries, extra_tasks, drafts, and experience_items.
  /// - One-time reset of B1 sample data (B1 entries, extra_tasks, drafts, entry_photos, linked experience items).
  /// - Deletes old B1 tasks and chapters so catalog v2 will be loaded fresh with 50 chapters and 465 tasks.
  static Future<void> migrateV2ToV3(
    Database db, {
    bool wipeB1SampleData = true,
  }) async {
    Future<bool> tableExists(String table) async {
      final res = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [table],
      );
      return res.isNotEmpty;
    }

    Future<void> addColumnIfNotExists(String table, String colDef) async {
      if (!await tableExists(table)) return;
      final colName = colDef.split(' ').first;
      final info = await db.rawQuery('PRAGMA table_info($table)');
      final exists = info.any(
        (row) =>
            (row['name'] as String).toLowerCase() == colName.toLowerCase(),
      );
      if (!exists) {
        await db.execute('ALTER TABLE $table ADD COLUMN $colDef');
      }
    }

    await addColumnIfNotExists('chapters', 'section TEXT');
    await addColumnIfNotExists('tasks', 'pdf_page INTEGER');
    await addColumnIfNotExists('tasks', 'pdf_y_center REAL');
    await addColumnIfNotExists('tasks', 'xlsx_row INTEGER');
    await addColumnIfNotExists(
      'entries',
      "bakim_tipi TEXT NOT NULL DEFAULT 'Line'",
    );
    await addColumnIfNotExists('entries', 'sure_saat REAL');
    await addColumnIfNotExists(
      'extra_tasks',
      "bakim_tipi TEXT NOT NULL DEFAULT 'Line'",
    );
    await addColumnIfNotExists('extra_tasks', 'sure_saat REAL');
    await addColumnIfNotExists(
      'extra_tasks',
      "is_tipi TEXT NOT NULL DEFAULT ''",
    );
    await addColumnIfNotExists(
      'drafts',
      "bakim_tipi TEXT NOT NULL DEFAULT 'Line'",
    );
    await addColumnIfNotExists('drafts', 'sure_saat REAL');
    await addColumnIfNotExists('drafts', "is_tipi TEXT NOT NULL DEFAULT ''");
    await addColumnIfNotExists(
      'experience_items',
      "maintenance_type TEXT NOT NULL DEFAULT ''",
    );

    // Section 4.4: One-time wipe of B1 sample records
    if (wipeB1SampleData && await tableExists('logbooks')) {
      final b1Logbooks = await db.query(
        'logbooks',
        columns: ['id'],
        where: "catalog IN ('B1', 'B1.1')",
      );
      final b1LbIds = b1Logbooks.map((r) => r['id'] as String).toList();
      if (b1LbIds.isNotEmpty) {
        final inClause = List.filled(b1LbIds.length, '?').join(',');

        // Delete photos of entries and extra tasks
        if (await tableExists('photos') &&
            await tableExists('entries') &&
            await tableExists('extra_tasks')) {
          await db.execute('''
            DELETE FROM photos WHERE (owner_type = 'entry' AND owner_id IN (
              SELECT id FROM entries WHERE logbook_id IN ($inClause)
            )) OR (owner_type = 'extra_task' AND owner_id IN (
              SELECT id FROM extra_tasks WHERE logbook_id IN ($inClause)
            ))
          ''', [...b1LbIds, ...b1LbIds]);
        }

        if (await tableExists('entry_photos') &&
            await tableExists('entries') &&
            await tableExists('extra_tasks')) {
          await db.execute('''
            DELETE FROM entry_photos WHERE (entry_id IN (
              SELECT id FROM entries WHERE logbook_id IN ($inClause)
            )) OR (extra_task_id IN (
              SELECT id FROM extra_tasks WHERE logbook_id IN ($inClause)
            ))
          ''', [...b1LbIds, ...b1LbIds]);
        }

        // Delete linked experience items from Logbook
        if (await tableExists('experience_items') &&
            await tableExists('entries') &&
            await tableExists('extra_tasks')) {
          await db.execute('''
            DELETE FROM experience_items WHERE (logbook_entry_id IN (
              SELECT id FROM entries WHERE logbook_id IN ($inClause)
            )) OR (logbook_extra_id IN (
              SELECT id FROM extra_tasks WHERE logbook_id IN ($inClause)
            ))
          ''', [...b1LbIds, ...b1LbIds]);
        }

        // Delete entries, extra tasks, drafts
        if (await tableExists('entries')) {
          await db.delete(
            'entries',
            where: 'logbook_id IN ($inClause)',
            whereArgs: b1LbIds,
          );
        }
        if (await tableExists('extra_tasks')) {
          await db.delete(
            'extra_tasks',
            where: 'logbook_id IN ($inClause)',
            whereArgs: b1LbIds,
          );
        }
        if (await tableExists('drafts')) {
          await db.delete(
            'drafts',
            where: 'logbook_id IN ($inClause)',
            whereArgs: b1LbIds,
          );
        }
      }
    }

    // Delete old B1 tasks and chapters so v2 will reload
    if (await tableExists('tasks')) {
      await db.delete('tasks', where: "catalog IN ('B1', 'B1.1')");
    }
    if (await tableExists('chapters')) {
      await db.delete('chapters', where: "catalog IN ('B1', 'B1.1')");
    }
    if (await tableExists('catalogs')) {
      await db.delete('catalogs', where: "kod IN ('B1', 'B1.1')");
    }
  }

  Future<void> _createV4Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS followup_notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        note_type TEXT NOT NULL DEFAULT 'fault',
        status TEXT NOT NULL DEFAULT 'open',
        date TEXT NOT NULL,
        ata_chapter TEXT NOT NULL DEFAULT '',
        ac_type TEXT NOT NULL DEFAULT '',
        registration TEXT NOT NULL DEFAULT '',
        station TEXT NOT NULL DEFAULT '',
        fault_messages_json TEXT NOT NULL DEFAULT '[]',
        symptom TEXT NOT NULL DEFAULT '',
        cause TEXT NOT NULL DEFAULT '',
        solution TEXT NOT NULL DEFAULT '',
        references_json TEXT NOT NULL DEFAULT '[]',
        parts_json TEXT NOT NULL DEFAULT '[]',
        tags_json TEXT NOT NULL DEFAULT '[]',
        follow_up_date TEXT,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        search_text_norm TEXT NOT NULL DEFAULT '',
        search_codes_norm TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_status ON followup_notes (status)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_ata ON followup_notes (ata_chapter)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_ac_type ON followup_notes (ac_type)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_reg ON followup_notes (registration)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_date ON followup_notes (follow_up_date)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_updated ON followup_notes (is_pinned DESC, updated_at DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS followup_timeline (
        id TEXT PRIMARY KEY,
        note_id TEXT NOT NULL,
        date TEXT NOT NULL,
        message TEXT NOT NULL,
        status_after TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_timeline_note ON followup_timeline (note_id, date ASC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS followup_links (
        id TEXT PRIMARY KEY,
        note_id TEXT NOT NULL,
        target_type TEXT NOT NULL,
        target_id TEXT NOT NULL,
        target_label TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_links_note ON followup_links (note_id)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_followup_links_target ON followup_links (target_type, target_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS followup_saved_filters (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        filter_json TEXT NOT NULL,
        sira INTEGER NOT NULL DEFAULT 0
      )
    ''');

    try {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS followup_fts USING fts5(
          note_id UNINDEXED,
          search_text_norm,
          search_codes_norm
        )
      ''');
    } catch (_) {
      // FTS5 modülü derlenmemiş bir SQLite ortamında ise search_text_norm sütunu kullanılır.
    }
  }

  /// Follow-Up Güncellemesi Faz 1: Mevcut v3 veritabanını hiçbir Logbook veya Experience
  /// verisini silmeden v4'e yükseltir.
  static Future<void> migrateV3ToV4(DatabaseExecutor db) async {
    final service = DatabaseService();
    await service._createV4Tables(db);
  }

  /// Rapor 4 Böl. 4.2: v4 -> v5 veri hijyeni göçü.
  /// Kirli hızlı seçim ve onaylayıcı kayıtlarını temizler, kategori başına en fazla 5 öğeye indirir.
  static Future<void> migrateV4ToV5(DatabaseExecutor db) async {
    await cleanupPollutedLookupsAndSupervisors(db);
  }

  /// Hem göç sırasında hem yedek geri yükleme / açılışta çağrılabilen idempotent veri temizliği.
  static Future<void> cleanupPollutedLookupsAndSupervisors(
    DatabaseExecutor db,
  ) async {
    Future<bool> tableExists(String table) async {
      final res = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [table],
      );
      return res.isNotEmpty;
    }

    if (await tableExists('lookups')) {
      final lookupRows = await db.query(
        'lookups',
        orderBy: 'son_kullanim DESC, id DESC',
      );
      final keptLowerByType = <String, Set<String>>{};
      final keptCountByType = <String, int>{};

      for (final row in lookupRows) {
        final id = row['id'] as int?;
        if (id == null) continue;
        final tur = (row['tur'] as String?) ?? '';
        final rawVal = (row['deger'] as String?) ?? '';

        final validType = LookupType.values.any((t) => t.dbKey == tur);
        if (!validType) {
          await db.delete('lookups', where: 'id = ?', whereArgs: [id]);
          continue;
        }

        final type = LookupType.fromKey(tur);
        final cleaned = LookupSanitizer.sanitizeLookup(type, rawVal);
        if (cleaned == null) {
          await db.delete('lookups', where: 'id = ?', whereArgs: [id]);
          continue;
        }

        final seenSet = keptLowerByType.putIfAbsent(tur, () => <String>{});
        final currentCount = keptCountByType[tur] ?? 0;
        if (currentCount >= LookupSanitizer.maxQuickPickItems ||
            !seenSet.add(cleaned.toLowerCase())) {
          await db.delete('lookups', where: 'id = ?', whereArgs: [id]);
          continue;
        }

        keptCountByType[tur] = currentCount + 1;
        if (cleaned != rawVal) {
          try {
            await db.update(
              'lookups',
              {'deger': cleaned},
              where: 'id = ?',
              whereArgs: [id],
            );
          } catch (_) {
            // Canonical value already exists under another id
            await db.delete('lookups', where: 'id = ?', whereArgs: [id]);
          }
        }
      }
    }

    // Kirli onaylayıcı kayıtlarını temizle ve kullanılmayanları 5 ile sınırla
    if (!await tableExists('supervisors')) return;
    final supRows = await db.query(
      'supervisors',
      orderBy: 'son_kullanim DESC, ad_soyad ASC',
    );
    final dirtySupIds = <String>[];
    final cleanSupIds = <String>[];

    for (final row in supRows) {
      final id = (row['id'] as String?) ?? '';
      final name = (row['ad_soyad'] as String?) ?? '';
      if (id.isEmpty) continue;
      if (LookupSanitizer.sanitizeSupervisorName(name) == null) {
        dirtySupIds.add(id);
      } else {
        cleanSupIds.add(id);
      }
    }

    if (dirtySupIds.isNotEmpty) {
      final placeholders = List.filled(dirtySupIds.length, '?').join(',');
      for (final tbl in const ['entries', 'extra_tasks', 'experience_items']) {
        if (await tableExists(tbl)) {
          await db.update(
            tbl,
            {'supervisor_id': ''},
            where: 'supervisor_id IN ($placeholders)',
            whereArgs: dirtySupIds,
          );
        }
      }
      await db.delete(
        'supervisors',
        where: 'id IN ($placeholders)',
        whereArgs: dirtySupIds,
      );
    }

    if (cleanSupIds.length > LookupSanitizer.maxQuickPickItems) {
      final referencedIds = <String>{};
      for (final tbl in const ['entries', 'extra_tasks', 'experience_items']) {
        if (await tableExists(tbl)) {
          final refs = await db.rawQuery(
            "SELECT DISTINCT supervisor_id FROM $tbl WHERE supervisor_id IS NOT NULL AND supervisor_id != ''",
          );
          for (final r in refs) {
            final sid = r['supervisor_id'] as String?;
            if (sid != null && sid.isNotEmpty) referencedIds.add(sid);
          }
        }
      }
      for (var i = LookupSanitizer.maxQuickPickItems; i < cleanSupIds.length; i++) {
        final sid = cleanSupIds[i];
        if (!referencedIds.contains(sid)) {
          await db.delete('supervisors', where: 'id = ?', whereArgs: [sid]);
        }
      }
    }
  }

  /// v5 -> v6 performans göçü: sık sorgulanan tablolar için eksik indeksleri oluşturur.
  static Future<void> migrateV5ToV6(DatabaseExecutor db) async {
    final existingTablesRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final existingTables = existingTablesRows
        .map((r) => r['name']?.toString())
        .whereType<String>()
        .toSet();

    Future<void> createIndexIfTableExists(
      String tableName,
      String indexSql,
    ) async {
      if (existingTables.contains(tableName)) {
        await db.execute(indexSql);
      }
    }

    await createIndexIfTableExists('chapters', '''
      CREATE INDEX IF NOT EXISTS idx_chapters_catalog_sira
      ON chapters (catalog, sira)
    ''');
    await createIndexIfTableExists('tasks', '''
      CREATE INDEX IF NOT EXISTS idx_tasks_catalog_chapter
      ON tasks (catalog, chapter_id, no)
    ''');
    await createIndexIfTableExists('tasks', '''
      CREATE INDEX IF NOT EXISTS idx_tasks_ortak_anahtar
      ON tasks (ortak_anahtar)
    ''');
    await createIndexIfTableExists('entries', '''
      CREATE INDEX IF NOT EXISTS idx_entries_logbook_active
      ON entries (logbook_id, aktif_mi)
    ''');
    await createIndexIfTableExists('extra_tasks', '''
      CREATE INDEX IF NOT EXISTS idx_extra_tasks_logbook
      ON extra_tasks (logbook_id, sira)
    ''');
    await createIndexIfTableExists('entry_photos', '''
      CREATE INDEX IF NOT EXISTS idx_entry_photos_entry
      ON entry_photos (entry_id)
    ''');
    await createIndexIfTableExists('entry_photos', '''
      CREATE INDEX IF NOT EXISTS idx_entry_photos_extra
      ON entry_photos (extra_task_id)
    ''');
  }

  Future<void> close() async {
    _openingDb = null;
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
