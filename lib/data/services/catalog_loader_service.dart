import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database_service.dart';

class CatalogLoaderService {
  final DatabaseService _databaseService;

  CatalogLoaderService(this._databaseService);

  Future<void> ensureCatalogsLoaded() async {
    final db = await _databaseService.database;

    var b1Loaded = false;
    final b1Catalog = await db.query(
      'catalogs',
      columns: ['surum'],
      where: 'kod = ?',
      whereArgs: ['B1'],
      limit: 1,
    );
    if (b1Catalog.isNotEmpty && ((b1Catalog.first['surum'] as int?) ?? 0) >= 2) {
      final cntRes = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM tasks WHERE catalog = ?',
        ['B1'],
      );
      final cnt = (cntRes.first['cnt'] as int?) ?? 0;
      if (cnt >= 465) {
        b1Loaded = true;
      }
    }
    if (!b1Loaded) {
      try {
        final b1v2Json =
            await rootBundle.loadString('assets/catalogs/catalog_b1_v2.json');
        await loadCatalogFromJsonString(b1v2Json);
      } catch (_) {
        final b1Json =
            await rootBundle.loadString('assets/catalogs/catalog_b1_v1.json');
        await loadCatalogFromJsonString(b1Json);
      }
    }

    var b2Loaded = false;
    final b2Catalog = await db.query(
      'catalogs',
      columns: ['surum'],
      where: 'kod = ?',
      whereArgs: ['B2'],
      limit: 1,
    );
    if (b2Catalog.isNotEmpty && ((b2Catalog.first['surum'] as int?) ?? 0) >= 0) {
      final cntRes = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM tasks WHERE catalog = ?',
        ['B2'],
      );
      final cnt = (cntRes.first['cnt'] as int?) ?? 0;
      if (cnt > 0) {
        b2Loaded = true;
      }
    }
    if (!b2Loaded) {
      try {
        final b2Json =
            await rootBundle.loadString('assets/catalogs/catalog_b2_v0.json');
        await loadCatalogFromJsonString(b2Json);
      } catch (_) {
        final b2Fallback =
            await rootBundle.loadString('assets/catalogs/catalog_b2_v1.json');
        await loadCatalogFromJsonString(b2Fallback);
      }
    }

    final ataCntRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ata_chapters',
    );
    final ataCnt = (ataCntRes.first['cnt'] as int?) ?? 0;
    if (ataCnt < 40) {
      try {
        final ataJson =
            await rootBundle.loadString('assets/catalogs/ata_chapters.json');
        await loadAtaChaptersFromJsonString(ataJson);
      } catch (_) {
        // Fallback: derive ATA chapters from B1 chapters if asset not loaded
        await _populateAtaChaptersFromCatalogChapters();
      }
    }
  }

  Future<void> loadAtaChaptersFromJsonString(String jsonStr) async {
    final list = (json.decode(jsonStr) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      for (final item in list) {
        await txn.insert(
          'ata_chapters',
          {
            'ata_no': (item['ata_no'] as String).padLeft(2, '0'),
            'ad': item['ad'] as String,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> _populateAtaChaptersFromCatalogChapters() async {
    final db = await _databaseService.database;
    final rows = await db.query('chapters', orderBy: 'sira ASC');
    await db.transaction((txn) async {
      for (final r in rows) {
        await txn.insert(
          'ata_chapters',
          {
            'ata_no': (r['ata_no'] as String).padLeft(2, '0'),
            'ad': r['ad'] as String,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  Future<void> loadCatalogFromJsonString(String jsonStr) async {
    final data = json.decode(jsonStr) as Map<String, dynamic>;
    final isV2 = data.containsKey('catalog') ||
        (data['chapters'] is List &&
            (data['chapters'] as List).isNotEmpty &&
            (data['chapters'][0] as Map).containsKey('tasks'));

    if (isV2) {
      final rawCatalog = (data['catalog'] as String?) ?? 'B1';
      final kod =
          (rawCatalog == 'B1.1' || rawCatalog == 'B1') ? 'B1' : rawCatalog;
      final surum = (data['version'] ?? data['surum'] ?? 2) as int;
      final ad = 'B1.1 OJT Record Form';
      final aciklama =
          'Uçak Bakım Teknisyeni B1 Deneyim Kayıt Defteri (50 Chapter · 465 İş)';
      final chaptersList =
          (data['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();

      final totalTasks = (data['totals'] is Map)
          ? ((data['totals']['tasks'] as int?) ?? 465)
          : 465;

      final db = await _databaseService.database;

      final existing = await db.query(
        'catalogs',
        where: 'kod = ?',
        whereArgs: [kod],
      );

      if (existing.isNotEmpty) {
        final existingSurum = existing.first['surum'] as int;
        final taskCountResult = await db.rawQuery(
          'SELECT COUNT(*) AS cnt FROM tasks WHERE catalog = ?',
          [kod],
        );
        final currentCount = (taskCountResult.first['cnt'] as int?) ?? 0;
        if (existingSurum == surum && currentCount == totalTasks) {
          await _populateAtaChaptersFromCatalogChapters();
          return;
        }
      }

      await db.transaction((txn) async {
        await txn.insert(
          'catalogs',
          {
            'kod': kod,
            'surum': surum,
            'ad': ad,
            'aciklama': aciklama,
            'aktif_mi': 1,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        await txn.delete('chapters', where: 'catalog = ?', whereArgs: [kod]);
        await txn.delete('tasks', where: 'catalog = ?', whereArgs: [kod]);

        for (final ch in chaptersList) {
          final code = ch['code'] as String; // e.g. '05-00'
          final ataNo = code.split('-').first.padLeft(2, '0');
          final chId = '${kod.toLowerCase()}_ch_$ataNo';
          final chName = ch['name'] as String;
          final order = ch['order'] as int;
          final section = ch['section'] as String?;

          await txn.insert(
            'chapters',
            {
              'id': chId,
              'catalog': kod,
              'ata_no': ataNo,
              'ad': chName,
              'sira': order,
              'section': section,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );

          await txn.insert(
            'ata_chapters',
            {'ata_no': ataNo, 'ad': chName},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );

          final tasksList =
              (ch['tasks'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ??
                  const [];
          for (final t in tasksList) {
            final tId = t['id'] as String;
            final no = t['no'] as int;
            final desc = t['desc'] as String;
            final typeStr = (t['type'] as String?) ?? '';
            final pdfPage = t['pdf_page'] as int?;
            final pdfYCenter = (t['pdf_y_center'] as num?)?.toDouble();
            final xlsxRow = t['xlsx_row'] as int?;

            await txn.insert(
              'tasks',
              {
                'id': tId,
                'catalog': kod,
                'chapter_id': chId,
                'no': no,
                'aciklama': desc,
                'uzun_mu': desc.length > 80 ? 1 : 0,
                'ortak_anahtar': tId,
                'is_tipi': typeStr,
                'pdf_page': pdfPage,
                'pdf_y_center': pdfYCenter,
                'xlsx_row': xlsxRow,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });

      await _populateAtaChaptersFromCatalogChapters();
      return;
    }

    final kod = data['kod'] as String;
    final surum = data['surum'] as int;
    final ad = (data['ad'] as String?) ?? kod;
    final aciklama = (data['aciklama'] as String?) ?? '';
    final aktifMi = (data['aktif_mi'] as bool?) ?? true;
    final chapters =
        (data['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    final tasks = (data['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();

    final db = await _databaseService.database;

    final existing = await db.query(
      'catalogs',
      where: 'kod = ?',
      whereArgs: [kod],
    );

    if (existing.isNotEmpty) {
      final existingSurum = existing.first['surum'] as int;
      final taskCountResult = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM tasks WHERE catalog = ?',
        [kod],
      );
      final currentCount = (taskCountResult.first['cnt'] as int?) ?? 0;
      if (existingSurum == surum && currentCount == tasks.length) {
        await _populateAtaChaptersFromCatalogChapters();
        return;
      }
    }

    await db.transaction((txn) async {
      final oldTasks = await txn.query(
        'tasks',
        where: 'catalog = ?',
        whereArgs: [kod],
      );
      final oldTaskKeyById = <String, String>{};
      for (final row in oldTasks) {
        oldTaskKeyById[row['id'] as String] =
            (row['ortak_anahtar'] as String?) ?? '';
      }

      await txn.insert(
        'catalogs',
        {
          'kod': kod,
          'surum': surum,
          'ad': ad,
          'aciklama': aciklama,
          'aktif_mi': aktifMi ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete('chapters', where: 'catalog = ?', whereArgs: [kod]);
      await txn.delete('tasks', where: 'catalog = ?', whereArgs: [kod]);

      final newTaskIdByKey = <String, String>{};
      final newTaskIds = <String>{};

      for (final ch in chapters) {
        final ataNo = (ch['ata_no'] as String).padLeft(2, '0');
        final chName = ch['ad'] as String;
        await txn.insert(
          'chapters',
          {
            'id': ch['id'],
            'catalog': ch['catalog'] ?? kod,
            'ata_no': ataNo,
            'ad': chName,
            'sira': ch['sira'],
            'section': ch['section'] as String?,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.insert(
          'ata_chapters',
          {'ata_no': ataNo, 'ad': chName},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      for (final t in tasks) {
        final tId = t['id'] as String;
        final ortakKey = (t['ortak_anahtar'] as String?) ?? '';
        newTaskIds.add(tId);
        if (ortakKey.isNotEmpty) {
          newTaskIdByKey[ortakKey] = tId;
        }
        await txn.insert(
          'tasks',
          {
            'id': tId,
            'catalog': t['catalog'] ?? kod,
            'chapter_id': t['chapter_id'],
            'no': t['no'],
            'aciklama': t['aciklama'],
            'uzun_mu': (t['uzun_mu'] == true || t['uzun_mu'] == 1) ? 1 : 0,
            'ortak_anahtar': ortakKey,
            'is_tipi': t['is_tipi'] ?? 'Inspection',
            'pdf_page': t['pdf_page'] as int?,
            'pdf_y_center': (t['pdf_y_center'] as num?)?.toDouble(),
            'xlsx_row': t['xlsx_row'] as int?,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      if (oldTaskKeyById.isNotEmpty) {
        for (final entry in oldTaskKeyById.entries) {
          final oldId = entry.key;
          final ortakKey = entry.value;
          if (!newTaskIds.contains(oldId) && ortakKey.isNotEmpty) {
            final mappedNewId = newTaskIdByKey[ortakKey];
            if (mappedNewId != null) {
              await txn.update(
                'entries',
                {'task_id': mappedNewId},
                where: 'task_id = ?',
                whereArgs: [oldId],
              );
            }
          }
        }
      }
    });
    await _populateAtaChaptersFromCatalogChapters();
  }
}
