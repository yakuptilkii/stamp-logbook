import 'dart:convert';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/utils/followup_search_engine.dart';
import '../../core/utils/lookup_sanitizer.dart';
import '../../domain/models/catalog_models.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/followup_models.dart';
import '../../domain/models/logbook_models.dart';
import '../../domain/models/progress_models.dart';
import '../services/database_service.dart';

class DeletedEntrySnapshot {
  final EntryModel deletedEntry;
  final String? previousNewlyActivatedEntryId;
  final ExperienceItemModel? deletedLinkedExperienceItem;

  const DeletedEntrySnapshot({
    required this.deletedEntry,
    this.previousNewlyActivatedEntryId,
    this.deletedLinkedExperienceItem,
  });
}

class DeletedExtraTaskSnapshot {
  final ExtraTaskModel deletedExtraTask;
  final ExperienceItemModel? deletedLinkedExperienceItem;

  const DeletedExtraTaskSnapshot({
    required this.deletedExtraTask,
    this.deletedLinkedExperienceItem,
  });
}

class LogbookRepository {
  final DatabaseService _databaseService;

  LogbookRepository(this._databaseService);

  int _idCounter = 0;

  String _generateId(String prefix) {
    _idCounter++;
    final now = DateTime.now().microsecondsSinceEpoch;
    return '${prefix}_${now}_$_idCounter';
  }

  // ===========================================================================
  // ONBOARDING, SETTINGS & LOGBOOK SELECTION
  // ===========================================================================

  Future<bool> isOnboardingDone() async {
    final val = await getSetting('onboarding_done');
    if (val == '1' || val == 'true') return true;
    // Section 3.3: Existing users who already selected a logbook skip onboarding
    final active = await getActiveLogbook();
    if (active != null) {
      await setSetting('onboarding_done', '1');
      await setSetting('license_category', active.catalog);
      return true;
    }
    return false;
  }

  Future<String> getLicenseCategory() async {
    final val = await getSetting('license_category');
    if (val == 'B1' || val == 'B2') return val!;
    final active = await getActiveLogbook();
    return active?.catalog ?? 'B1';
  }

  Future<void> setLicenseCategory(String category) async {
    await setSetting('license_category', category);
    await selectOrCreateLogbook(category);
  }

  Future<bool> isB2LogbookEnabled() async {
    final val = await getSetting('b2_logbook_enabled');
    return val == '1' || val == 'true';
  }

  Future<void> setB2LogbookEnabled(bool enabled) async {
    await setSetting('b2_logbook_enabled', enabled ? '1' : '0');
  }

  Future<bool> isLogbookToExperienceEnabled() async {
    final val = await getSetting('logbook_to_experience');
    return val == '1' || val == 'true';
  }

  Future<void> setLogbookToExperienceEnabled(bool enabled) async {
    await setSetting('logbook_to_experience', enabled ? '1' : '0');
  }

  Future<LogbookModel?> getActiveLogbook() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'logbooks',
      where: 'aktif_mi = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return LogbookModel.fromMap(rows.first);
  }

  Future<List<LogbookModel>> getAllLogbooks() async {
    final db = await _databaseService.database;
    final rows = await db.query('logbooks', orderBy: 'olusturma ASC');
    return rows.map(LogbookModel.fromMap).toList();
  }

  Future<LogbookModel> selectOrCreateLogbook(String catalogCode) async {
    final db = await _databaseService.database;
    return db.transaction((txn) async {
      await txn.update('logbooks', {'aktif_mi': 0});

      final existing = await txn.query(
        'logbooks',
        where: 'catalog = ?',
        whereArgs: [catalogCode],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final id = existing.first['id'] as String;
        await txn.update(
          'logbooks',
          {'aktif_mi': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
        final updated = await txn.query(
          'logbooks',
          where: 'id = ?',
          whereArgs: [id],
        );
        return LogbookModel.fromMap(updated.first);
      }

      final id = 'logbook_${catalogCode.toLowerCase()}';
      final now = DateTime.now();
      final model = LogbookModel(
        id: id,
        catalog: catalogCode,
        olusturma: now,
        aktifMi: true,
      );
      await txn.insert('logbooks', model.toMap());
      await txn.insert(
        'training_info',
        TrainingInfoModel(logbookId: id).toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      return model;
    });
  }

  // ===========================================================================
  // CATALOG, ATA CHAPTERS, CHAPTERS & TASKS
  // ===========================================================================

  Future<List<CatalogInfo>> getCatalogs() async {
    final db = await _databaseService.database;
    final rows = await db.query('catalogs', orderBy: 'kod ASC');
    return rows.map(CatalogInfo.fromMap).toList();
  }

  Future<List<AtaChapterModel>> getAtaChapters() async {
    final db = await _databaseService.database;
    final rows = await db.query('ata_chapters', orderBy: 'ata_no ASC');
    return rows.map(AtaChapterModel.fromMap).toList();
  }

  Future<List<ChapterModel>> getChapters(String catalogCode) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'chapters',
      where: 'catalog = ?',
      whereArgs: [catalogCode],
      orderBy: 'sira ASC',
    );
    return rows.map(ChapterModel.fromMap).toList();
  }

  Future<List<TaskModel>> getTasksForCatalog(String catalogCode) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'tasks',
      where: 'catalog = ?',
      whereArgs: [catalogCode],
      orderBy: 'chapter_id ASC, no ASC',
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  Future<List<TaskModel>> getTasksForChapter(String chapterId) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'tasks',
      where: 'chapter_id = ?',
      whereArgs: [chapterId],
      orderBy: 'no ASC',
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  Future<List<TaskWithStatus>> getAllTasksWithStatus({
    required String logbookId,
    required String catalogCode,
  }) async {
    final db = await _databaseService.database;
    final chapters = await getChapters(catalogCode);
    final chapterById = {for (final c in chapters) c.id: c};
    final tasks = await getTasksForCatalog(catalogCode);

    final activeRows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ? AND e.aktif_mi = 1
    ''', [logbookId]);

    final photosByEntryId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.entry,
    );

    final activeByTaskId = <String, EntryModel>{};
    for (final row in activeRows) {
      final eId = row['id'] as String;
      final entry = EntryModel.fromMap(
        row,
        photos: photosByEntryId[eId] ?? const [],
      );
      activeByTaskId[entry.taskId] = entry;
    }

    final countRows = await db.rawQuery('''
      SELECT task_id, COUNT(*) AS cnt
      FROM entries
      WHERE logbook_id = ?
      GROUP BY task_id
    ''', [logbookId]);
    final countsByTaskId = <String, int>{};
    for (final row in countRows) {
      countsByTaskId[row['task_id'] as String] = (row['cnt'] as int?) ?? 0;
    }

    final result = <TaskWithStatus>[];
    for (final t in tasks) {
      final ch = chapterById[t.chapterId];
      if (ch == null) continue;
      result.add(
        TaskWithStatus(
          task: t,
          chapter: ch,
          activeEntry: activeByTaskId[t.id],
          totalEntryCount: countsByTaskId[t.id] ?? 0,
        ),
      );
    }
    return result;
  }

  // ===========================================================================
  // PROGRESS CALCULATIONS (SECTION 7)
  // ===========================================================================

  Future<OverallProgress> getOverallProgress({
    required String logbookId,
    required String catalogCode,
    DateTime? now,
  }) async {
    final db = await _databaseService.database;
    final chapters = await getChapters(catalogCode);

    final taskCountRows = await db.rawQuery('''
      SELECT chapter_id, COUNT(*) AS cnt
      FROM tasks
      WHERE catalog = ?
      GROUP BY chapter_id
    ''', [catalogCode]);
    final totalByChapter = <String, int>{};
    for (final r in taskCountRows) {
      totalByChapter[r['chapter_id'] as String] = (r['cnt'] as int?) ?? 0;
    }

    final activeCountRows = await db.rawQuery('''
      SELECT t.chapter_id, COUNT(e.id) AS cnt
      FROM entries e
      INNER JOIN tasks t ON t.id = e.task_id
      WHERE e.logbook_id = ? AND e.aktif_mi = 1 AND t.catalog = ?
      GROUP BY t.chapter_id
    ''', [logbookId, catalogCode]);
    final completedByChapter = <String, int>{};
    for (final r in activeCountRows) {
      completedByChapter[r['chapter_id'] as String] = (r['cnt'] as int?) ?? 0;
    }

    final extraRows = await db.rawQuery('''
      SELECT chapter_no, COUNT(*) AS cnt
      FROM extra_tasks
      WHERE logbook_id = ?
      GROUP BY chapter_no
    ''', [logbookId]);
    final extraByAta = <String, int>{};
    var totalExtraTasks = 0;
    for (final r in extraRows) {
      final c = (r['cnt'] as int?) ?? 0;
      extraByAta[r['chapter_no'] as String] = c;
      totalExtraTasks += c;
    }

    final refNow = now ?? DateTime.now();
    final monthStart = DateTime(refNow.year, refNow.month, 1).toIso8601String();
    final nextMonthStart =
        DateTime(refNow.year, refNow.month + 1, 1).toIso8601String();
    final thisMonthRows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM entries e
      INNER JOIN tasks t ON t.id = e.task_id
      WHERE e.logbook_id = ? AND e.aktif_mi = 1
        AND e.tarih >= ? AND e.tarih < ?
    ''', [logbookId, monthStart, nextMonthStart]);
    final addedThisMonth = (thisMonthRows.first['cnt'] as int?) ?? 0;

    var totalCatalogTasks = 0;
    var totalCompletedTasks = 0;
    var completedChaptersCount = 0;
    final chapterProgressList = <ChapterProgress>[];

    for (final ch in chapters) {
      final tTotal = totalByChapter[ch.id] ?? 0;
      final tDone = completedByChapter[ch.id] ?? 0;
      final eCount = extraByAta[ch.ataNo] ?? 0;

      totalCatalogTasks += tTotal;
      totalCompletedTasks += tDone;
      if (tTotal > 0 && tDone >= tTotal) {
        completedChaptersCount++;
      }

      chapterProgressList.add(
        ChapterProgress(
          chapter: ch,
          completedTasks: tDone,
          totalTasks: tTotal,
          extraTasksCount: eCount,
        ),
      );
    }

    return OverallProgress(
      completedTasks: totalCompletedTasks,
      totalTasks: totalCatalogTasks,
      addedThisMonth: addedThisMonth,
      completedChapters: completedChaptersCount,
      totalChapters: chapters.length,
      extraTasksCount: totalExtraTasks,
      chapters: chapterProgressList,
    );
  }

  // ===========================================================================
  // ENTRIES, ACTIVE/PASSIVE MECHANICS & LOGBOOK->EXPERIENCE BRIDGE
  // ===========================================================================

  Future<List<EntryModel>> getEntriesForTask({
    required String logbookId,
    required String taskId,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ? AND e.task_id = ?
      ORDER BY e.aktif_mi DESC, e.tarih DESC, e.olusturma DESC
    ''', [logbookId, taskId]);

    final result = <EntryModel>[];
    for (final r in rows) {
      final entryId = r['id'] as String;
      final photos = await getPhotosForEntry(entryId);
      result.add(EntryModel.fromMap(r, photos: photos));
    }
    return result;
  }

  Future<EntryModel?> getActiveEntryForTask({
    required String logbookId,
    required String taskId,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ? AND e.task_id = ? AND e.aktif_mi = 1
      LIMIT 1
    ''', [logbookId, taskId]);
    if (rows.isEmpty) return null;
    final entryId = rows.first['id'] as String;
    final photos = await getPhotosForEntry(entryId);
    return EntryModel.fromMap(rows.first, photos: photos);
  }

  Future<bool> hasDuplicateEntry({
    required String logbookId,
    required String taskId,
    required DateTime tarih,
    required String registration,
    String? excludeEntryId,
  }) async {
    final db = await _databaseService.database;
    final normalizedDate =
        DateTime(tarih.year, tarih.month, tarih.day).toIso8601String();
    final normalizedReg = registration.trim().toUpperCase();
    final rows = await db.query(
      'entries',
      where: excludeEntryId != null
          ? 'logbook_id = ? AND task_id = ? AND tarih = ? AND registration = ? AND id != ?'
          : 'logbook_id = ? AND task_id = ? AND tarih = ? AND registration = ?',
      whereArgs: excludeEntryId != null
          ? [logbookId, taskId, normalizedDate, normalizedReg, excludeEntryId]
          : [logbookId, taskId, normalizedDate, normalizedReg],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<EntryModel> addEntry({
    required String logbookId,
    required String taskId,
    required DateTime tarih,
    required String location,
    required String acType,
    required String registration,
    String kayitRef = '',
    required String supervisorId,
    String bakimTipi = 'Line',
    double? sureSaat,
    bool makeActive = false,
    List<String> photoPaths = const [],
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();
    final entryId = _generateId('entry');
    final syncToExp = await isLogbookToExperienceEnabled();

    late final bool finalActiveState;

    await db.transaction((txn) async {
      final existingActive = await txn.query(
        'entries',
        where: 'logbook_id = ? AND task_id = ? AND aktif_mi = 1',
        whereArgs: [logbookId, taskId],
        limit: 1,
      );

      if (existingActive.isEmpty) {
        finalActiveState = true;
      } else if (makeActive) {
        await txn.update(
          'entries',
          {'aktif_mi': 0, 'guncelleme': now.toIso8601String()},
          where: 'logbook_id = ? AND task_id = ? AND aktif_mi = 1',
          whereArgs: [logbookId, taskId],
        );
        finalActiveState = true;
      } else {
        finalActiveState = false;
      }

      final entry = EntryModel(
        id: entryId,
        logbookId: logbookId,
        taskId: taskId,
        tarih: DateTime(tarih.year, tarih.month, tarih.day),
        location: location.trim().toUpperCase(),
        acType: acType.trim(),
        registration: registration.trim().toUpperCase(),
        kayitRef: kayitRef.trim(),
        supervisorId: supervisorId,
        bakimTipi: bakimTipi,
        sureSaat: sureSaat,
        aktifMi: finalActiveState,
        olusturma: now,
        guncelleme: now,
      );

      await txn.insert('entries', entry.toMap());

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.entry,
        ownerId: entryId,
        photoPaths: photoPaths,
        maxPhotos: 3,
      );

      await _recordLookupsInTxn(
        txn,
        location: location,
        acType: acType,
        registration: registration,
        supervisorId: supervisorId,
        now: now,
      );

      // Section 5.4: Logbook -> Experience bridge (includes both active and passive entries!)
      if (syncToExp) {
        await _upsertLinkedExperienceFromEntryInTxn(
          txn,
          entry: entry,
          photoPaths: photoPaths,
          now: now,
        );
      }
    });

    final allForTask = await getEntriesForTask(
      logbookId: logbookId,
      taskId: taskId,
    );
    return allForTask.firstWhere((e) => e.id == entryId);
  }

  Future<EntryModel> updateEntry({
    required EntryModel updated,
    required List<String> photoPaths,
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      if (updated.aktifMi) {
        await txn.update(
          'entries',
          {'aktif_mi': 0, 'guncelleme': now.toIso8601String()},
          where: 'logbook_id = ? AND task_id = ? AND id != ? AND aktif_mi = 1',
          whereArgs: [updated.logbookId, updated.taskId, updated.id],
        );
      }

      final toSave = updated.copyWith(guncelleme: now);
      await txn.update(
        'entries',
        toSave.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.entry,
        ownerId: updated.id,
        photoPaths: photoPaths,
        maxPhotos: 3,
      );

      await _recordLookupsInTxn(
        txn,
        location: updated.location,
        acType: updated.acType,
        registration: updated.registration,
        supervisorId: updated.supervisorId,
        now: now,
      );

      // Section 5.4: "Logbook kaydı düzenlenir -> Bağlı Experience item'ı da güncellenir"
      final linkedRows = await txn.query(
        'experience_items',
        where: 'logbook_entry_id = ?',
        whereArgs: [updated.id],
        limit: 1,
      );
      if (linkedRows.isNotEmpty) {
        await _upsertLinkedExperienceFromEntryInTxn(
          txn,
          entry: toSave,
          photoPaths: photoPaths,
          now: now,
        );
      }
    });

    final all = await getEntriesForTask(
      logbookId: updated.logbookId,
      taskId: updated.taskId,
    );
    return all.firstWhere((e) => e.id == updated.id);
  }

  Future<void> setActiveEntry(String entryId) async {
    final db = await _databaseService.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'entries',
        where: 'id = ?',
        whereArgs: [entryId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final logbookId = rows.first['logbook_id'] as String;
      final taskId = rows.first['task_id'] as String;

      await txn.update(
        'entries',
        {'aktif_mi': 0, 'guncelleme': now},
        where: 'logbook_id = ? AND task_id = ? AND aktif_mi = 1',
        whereArgs: [logbookId, taskId],
      );

      await txn.update(
        'entries',
        {'aktif_mi': 1, 'guncelleme': now},
        where: 'id = ?',
        whereArgs: [entryId],
      );
    });
  }

  Future<DeletedEntrySnapshot?> deleteEntry(
    String entryId, {
    String? replacementActiveEntryId,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.id = ?
      LIMIT 1
    ''', [entryId]);
    if (rows.isEmpty) return null;

    final photos = await getPhotosForEntry(entryId);
    final entry = EntryModel.fromMap(rows.first, photos: photos);
    String? newlyActivatedId;
    ExperienceItemModel? deletedLinkedItem;

    // Check if there is a linked ExperienceItem to delete & snapshot for Undo
    final linkedExpRows = await db.query(
      'experience_items',
      where: 'logbook_entry_id = ?',
      whereArgs: [entryId],
      limit: 1,
    );
    if (linkedExpRows.isNotEmpty) {
      final expId = linkedExpRows.first['id'] as String;
      final expPhotos = await getPhotosForOwner(
        PhotoOwnerType.experienceItem,
        expId,
      );
      deletedLinkedItem = ExperienceItemModel.fromMap(
        linkedExpRows.first,
        photos: expPhotos,
      );
    }

    await db.transaction((txn) async {
      await txn.delete(
        'entry_photos',
        where: 'entry_id = ?',
        whereArgs: [entryId],
      );
      await txn.delete(
        'photos',
        where: 'owner_type = ? AND owner_id = ?',
        whereArgs: [PhotoOwnerType.entry.dbKey, entryId],
      );
      await txn.delete('entries', where: 'id = ?', whereArgs: [entryId]);

      final linkedItem = deletedLinkedItem;
      if (linkedItem != null) {
        await txn.delete(
          'photos',
          where: 'owner_type = ? AND owner_id = ?',
          whereArgs: [
            PhotoOwnerType.experienceItem.dbKey,
            linkedItem.id,
          ],
        );
        await txn.delete(
          'experience_items',
          where: 'id = ?',
          whereArgs: [linkedItem.id],
        );
      }

      if (entry.aktifMi) {
        final remaining = await txn.query(
          'entries',
          where: 'logbook_id = ? AND task_id = ?',
          whereArgs: [entry.logbookId, entry.taskId],
          orderBy: 'tarih DESC, olusturma DESC',
        );
        if (remaining.isNotEmpty) {
          final targetId =
              replacementActiveEntryId ?? (remaining.first['id'] as String);
          newlyActivatedId = targetId;
          await txn.update(
            'entries',
            {
              'aktif_mi': 1,
              'guncelleme': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [targetId],
          );
        }
      }
    });

    return DeletedEntrySnapshot(
      deletedEntry: entry,
      previousNewlyActivatedEntryId: newlyActivatedId,
      deletedLinkedExperienceItem: deletedLinkedItem,
    );
  }

  Future<void> restoreDeletedEntry(DeletedEntrySnapshot snapshot) async {
    final db = await _databaseService.database;
    final entry = snapshot.deletedEntry;

    await db.transaction((txn) async {
      if (entry.aktifMi) {
        await txn.update(
          'entries',
          {'aktif_mi': 0},
          where: 'logbook_id = ? AND task_id = ? AND aktif_mi = 1',
          whereArgs: [entry.logbookId, entry.taskId],
        );
      }

      await txn.insert(
        'entries',
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.entry,
        ownerId: entry.id,
        photoPaths: entry.photos.map((p) => p.dosyaYolu).toList(),
        maxPhotos: 3,
      );

      final linked = snapshot.deletedLinkedExperienceItem;
      if (linked != null) {
        await txn.insert(
          'experience_items',
          linked.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _savePhotosInTxn(
          txn,
          ownerType: PhotoOwnerType.experienceItem,
          ownerId: linked.id,
          photoPaths: linked.photos.map((p) => p.path).toList(),
          maxPhotos: 5,
        );
      }
    });
  }

  Future<List<EntryPhotoModel>> getPhotosForEntry(String entryId) async {
    final unified = await getPhotosForOwner(PhotoOwnerType.entry, entryId);
    if (unified.isNotEmpty) {
      return unified.map((p) => p.toEntryPhotoModel()).toList();
    }
    final db = await _databaseService.database;
    final rows = await db.query(
      'entry_photos',
      where: 'entry_id = ?',
      whereArgs: [entryId],
      orderBy: 'sira ASC',
    );
    return rows.map(EntryPhotoModel.fromMap).toList();
  }

  Future<List<EntryPhotoModel>> getPhotosForExtraTask(
    String extraTaskId,
  ) async {
    final unified =
        await getPhotosForOwner(PhotoOwnerType.extraTask, extraTaskId);
    if (unified.isNotEmpty) {
      return unified.map((p) => p.toEntryPhotoModel()).toList();
    }
    final db = await _databaseService.database;
    final rows = await db.query(
      'entry_photos',
      where: 'extra_task_id = ?',
      whereArgs: [extraTaskId],
      orderBy: 'sira ASC',
    );
    return rows.map(EntryPhotoModel.fromMap).toList();
  }

  Future<List<PhotoModel>> getPhotosForOwner(
    PhotoOwnerType ownerType,
    String ownerId,
  ) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'photos',
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType.dbKey, ownerId],
      orderBy: 'sira ASC',
    );
    return rows.map(PhotoModel.fromMap).toList();
  }

  Future<Map<String, List<EntryPhotoModel>>> _getEntryPhotosMapForOwnerType(
    PhotoOwnerType ownerType,
  ) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'photos',
      where: 'owner_type = ?',
      whereArgs: [ownerType.dbKey],
      orderBy: 'sira ASC',
    );
    final map = <String, List<EntryPhotoModel>>{};
    for (final r in rows) {
      final pm = PhotoModel.fromMap(r);
      map.putIfAbsent(pm.ownerId, () => []).add(pm.toEntryPhotoModel());
    }
    return map;
  }

  Future<void> _savePhotosInTxn(
    Transaction txn, {
    required PhotoOwnerType ownerType,
    required String ownerId,
    required List<String> photoPaths,
    required int maxPhotos,
    bool firstPhotoFromScan = false,
  }) async {
    await txn.delete(
      'photos',
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType.dbKey, ownerId],
    );
    if (ownerType == PhotoOwnerType.entry) {
      await txn.delete(
        'entry_photos',
        where: 'entry_id = ?',
        whereArgs: [ownerId],
      );
    } else if (ownerType == PhotoOwnerType.extraTask) {
      await txn.delete(
        'entry_photos',
        where: 'extra_task_id = ?',
        whereArgs: [ownerId],
      );
    }

    for (var i = 0; i < photoPaths.length && i < maxPhotos; i++) {
      final pId = '${ownerId}_photo_${i + 1}';
      await txn.insert(
        'photos',
        {
          'id': pId,
          'owner_type': ownerType.dbKey,
          'owner_id': ownerId,
          'path': photoPaths[i],
          'sira': i + 1,
          'from_scan': (i == 0 && firstPhotoFromScan) ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      if (ownerType == PhotoOwnerType.entry ||
          ownerType == PhotoOwnerType.extraTask) {
        await txn.insert(
          'entry_photos',
          {
            'id': pId,
            'entry_id': ownerType == PhotoOwnerType.entry ? ownerId : null,
            'extra_task_id':
                ownerType == PhotoOwnerType.extraTask ? ownerId : null,
            'dosya_yolu': photoPaths[i],
            'sira': i + 1,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }
  }

  Future<List<EntryModel>> getActiveEntriesForLogbook(String logbookId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ? AND e.aktif_mi = 1
      ORDER BY e.tarih ASC
    ''', [logbookId]);
    final photosByEntryId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.entry,
    );
    final result = <EntryModel>[];
    for (final r in rows) {
      final id = r['id'] as String;
      result.add(
        EntryModel.fromMap(r, photos: photosByEntryId[id] ?? const []),
      );
    }
    return result;
  }

  Future<EntryModel?> getLastCreatedEntry(String logbookId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ?
      ORDER BY e.olusturma DESC
      LIMIT 1
    ''', [logbookId]);
    if (rows.isEmpty) return null;
    return EntryModel.fromMap(rows.first);
  }

  // ===========================================================================
  // EXTRA TASKS (ADDITIONAL TASKS — SECTION 4, 5, 8.6)
  // ===========================================================================

  Future<List<ExtraTaskModel>> getExtraTasks(String logbookId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT x.*, s.ad_soyad AS supervisor_name
      FROM extra_tasks x
      LEFT JOIN supervisors s ON s.id = x.supervisor_id
      WHERE x.logbook_id = ?
      ORDER BY x.sira ASC, x.tarih ASC
    ''', [logbookId]);
    final photosByExtraId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.extraTask,
    );
    final result = <ExtraTaskModel>[];
    for (final r in rows) {
      final id = r['id'] as String;
      result.add(
        ExtraTaskModel.fromMap(r, photos: photosByExtraId[id] ?? const []),
      );
    }
    return result;
  }

  Future<ExtraTaskModel> addExtraTask({
    required String logbookId,
    required String chapterNo,
    required String aciklama,
    required DateTime tarih,
    required String location,
    required String acType,
    required String registration,
    String kayitRef = '',
    required String supervisorId,
    String bakimTipi = 'Line',
    double? sureSaat,
    TaskType isTipi = TaskType.none,
    List<String> photoPaths = const [],
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();
    final extraId = _generateId('extra');
    final syncToExp = await isLogbookToExperienceEnabled();

    await db.transaction((txn) async {
      final maxRow = await txn.rawQuery(
        'SELECT COALESCE(MAX(sira), 0) AS max_sira FROM extra_tasks WHERE logbook_id = ?',
        [logbookId],
      );
      final nextSira = ((maxRow.first['max_sira'] as int?) ?? 0) + 1;

      final model = ExtraTaskModel(
        id: extraId,
        logbookId: logbookId,
        chapterNo: chapterNo.trim().padLeft(2, '0'),
        aciklama: aciklama.trim(),
        tarih: DateTime(tarih.year, tarih.month, tarih.day),
        location: location.trim().toUpperCase(),
        acType: acType.trim(),
        registration: registration.trim().toUpperCase(),
        kayitRef: kayitRef.trim(),
        supervisorId: supervisorId,
        bakimTipi: bakimTipi,
        sureSaat: sureSaat,
        isTipi: isTipi,
        sira: nextSira,
        olusturma: now,
        guncelleme: now,
      );

      await txn.insert('extra_tasks', model.toMap());

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.extraTask,
        ownerId: extraId,
        photoPaths: photoPaths,
        maxPhotos: 3,
      );

      await _recordLookupsInTxn(
        txn,
        location: location,
        acType: acType,
        registration: registration,
        supervisorId: supervisorId,
        now: now,
      );

      if (syncToExp) {
        await _upsertLinkedExperienceFromExtraInTxn(
          txn,
          extra: model,
          photoPaths: photoPaths,
          now: now,
        );
      }
    });

    final all = await getExtraTasks(logbookId);
    return all.firstWhere((e) => e.id == extraId);
  }

  Future<ExtraTaskModel> updateExtraTask({
    required ExtraTaskModel updated,
    required List<String> photoPaths,
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final toSave = updated.copyWith(guncelleme: now);
      await txn.update(
        'extra_tasks',
        toSave.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.extraTask,
        ownerId: updated.id,
        photoPaths: photoPaths,
        maxPhotos: 3,
      );

      await _recordLookupsInTxn(
        txn,
        location: updated.location,
        acType: updated.acType,
        registration: updated.registration,
        supervisorId: updated.supervisorId,
        now: now,
      );

      final linkedRows = await txn.query(
        'experience_items',
        where: 'logbook_extra_id = ?',
        whereArgs: [updated.id],
        limit: 1,
      );
      if (linkedRows.isNotEmpty) {
        await _upsertLinkedExperienceFromExtraInTxn(
          txn,
          extra: toSave,
          photoPaths: photoPaths,
          now: now,
        );
      }
    });

    final all = await getExtraTasks(updated.logbookId);
    return all.firstWhere((e) => e.id == updated.id);
  }

  Future<DeletedExtraTaskSnapshot?> deleteExtraTaskWithSnapshot(
    String extraTaskId,
  ) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT x.*, s.ad_soyad AS supervisor_name
      FROM extra_tasks x
      LEFT JOIN supervisors s ON s.id = x.supervisor_id
      WHERE x.id = ?
      LIMIT 1
    ''', [extraTaskId]);
    if (rows.isEmpty) return null;

    final photos = await getPhotosForExtraTask(extraTaskId);
    final deleted = ExtraTaskModel.fromMap(rows.first, photos: photos);

    ExperienceItemModel? deletedLinkedItem;
    final linkedRows = await db.query(
      'experience_items',
      where: 'logbook_extra_id = ?',
      whereArgs: [extraTaskId],
      limit: 1,
    );
    if (linkedRows.isNotEmpty) {
      final expId = linkedRows.first['id'] as String;
      final expPhotos = await getPhotosForOwner(
        PhotoOwnerType.experienceItem,
        expId,
      );
      deletedLinkedItem = ExperienceItemModel.fromMap(
        linkedRows.first,
        photos: expPhotos,
      );
    }

    await db.transaction((txn) async {
      await txn.delete(
        'entry_photos',
        where: 'extra_task_id = ?',
        whereArgs: [extraTaskId],
      );
      await txn.delete(
        'photos',
        where: 'owner_type = ? AND owner_id = ?',
        whereArgs: [PhotoOwnerType.extraTask.dbKey, extraTaskId],
      );
      await txn.delete(
        'extra_tasks',
        where: 'id = ?',
        whereArgs: [extraTaskId],
      );

      final linkedItem = deletedLinkedItem;
      if (linkedItem != null) {
        await txn.delete(
          'photos',
          where: 'owner_type = ? AND owner_id = ?',
          whereArgs: [
            PhotoOwnerType.experienceItem.dbKey,
            linkedItem.id,
          ],
        );
        await txn.delete(
          'experience_items',
          where: 'id = ?',
          whereArgs: [linkedItem.id],
        );
      }
    });

    return DeletedExtraTaskSnapshot(
      deletedExtraTask: deleted,
      deletedLinkedExperienceItem: deletedLinkedItem,
    );
  }

  Future<ExtraTaskModel?> deleteExtraTask(String extraTaskId) async {
    final snap = await deleteExtraTaskWithSnapshot(extraTaskId);
    return snap?.deletedExtraTask;
  }

  Future<void> restoreDeletedExtraTask(
    ExtraTaskModel extraTask, {
    ExperienceItemModel? linkedExperienceItem,
  }) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.insert(
        'extra_tasks',
        extraTask.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.extraTask,
        ownerId: extraTask.id,
        photoPaths: extraTask.photos.map((p) => p.dosyaYolu).toList(),
        maxPhotos: 3,
      );
      if (linkedExperienceItem != null) {
        await txn.insert(
          'experience_items',
          linkedExperienceItem.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _savePhotosInTxn(
          txn,
          ownerType: PhotoOwnerType.experienceItem,
          ownerId: linkedExperienceItem.id,
          photoPaths: linkedExperienceItem.photos.map((p) => p.path).toList(),
          maxPhotos: 5,
        );
      }
    });
  }

  // ===========================================================================
  // EXPERIENCE MODULE CRUD & LOGBOOK BRIDGE (SECTION 5)
  // ===========================================================================

  Future<List<ExperienceItemModel>> getExperienceItems({
    ExperienceFilterState? filter,
  }) async {
    final db = await _databaseService.database;

    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (filter != null) {
      if (filter.ataChapters.isNotEmpty) {
        final q = List.filled(filter.ataChapters.length, '?').join(',');
        whereClauses.add('x.ata_chapter IN ($q)');
        whereArgs.addAll(filter.ataChapters);
      }
      if (filter.acTypes.isNotEmpty) {
        final q = List.filled(filter.acTypes.length, '?').join(',');
        whereClauses.add('x.ac_type IN ($q)');
        whereArgs.addAll(filter.acTypes);
      }
      if (filter.registrations.isNotEmpty) {
        final q = List.filled(filter.registrations.length, '?').join(',');
        whereClauses.add('x.registration IN ($q)');
        whereArgs.addAll(filter.registrations);
      }
      if (filter.supervisorIds.isNotEmpty) {
        final q = List.filled(filter.supervisorIds.length, '?').join(',');
        whereClauses.add('x.supervisor_id IN ($q)');
        whereArgs.addAll(filter.supervisorIds);
      }
      if (filter.locations.isNotEmpty) {
        final q = List.filled(filter.locations.length, '?').join(',');
        whereClauses.add('x.location IN ($q)');
        whereArgs.addAll(filter.locations);
      }
      if (filter.sourceFilter != null) {
        whereClauses.add('x.source = ?');
        whereArgs.add(filter.sourceFilter!.dbKey);
      } else if (filter.sources.isNotEmpty) {
        final q = List.filled(filter.sources.length, '?').join(',');
        whereClauses.add('x.source IN ($q)');
        whereArgs.addAll(filter.sources.map((s) => s.dbKey));
      }
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT x.*, s.ad_soyad AS supervisor_name
      FROM experience_items x
      LEFT JOIN supervisors s ON s.id = x.supervisor_id
      $whereSql
      ORDER BY x.date DESC, x.created_at DESC
    ''', whereArgs);

    final photoRows = await db.query(
      'photos',
      where: 'owner_type = ?',
      whereArgs: [PhotoOwnerType.experienceItem.dbKey],
      orderBy: 'sira ASC',
    );
    final photosByOwnerId = <String, List<PhotoModel>>{};
    for (final pr in photoRows) {
      final pm = PhotoModel.fromMap(pr);
      photosByOwnerId.putIfAbsent(pm.ownerId, () => []).add(pm);
    }

    var items = rows.map((r) {
      final id = r['id'] as String;
      return ExperienceItemModel.fromMap(
        r,
        photos: photosByOwnerId[id] ?? const [],
      );
    }).toList();

    if (filter != null) {
      final q = filter.searchQuery.trim().toLowerCase();
      items = items.where((item) {
        if (q.isNotEmpty) {
          final match = item.description.toLowerCase().contains(q) ||
              item.recordRef.toLowerCase().contains(q) ||
              item.note.toLowerCase().contains(q) ||
              item.registration.toLowerCase().contains(q) ||
              item.acType.toLowerCase().contains(q);
          if (!match) return false;
        }
        if (filter.ataChapters.isNotEmpty &&
            !filter.ataChapters.contains(item.ataChapter)) {
          return false;
        }
        if (filter.acTypes.isNotEmpty &&
            !filter.acTypes.contains(item.acType)) {
          return false;
        }
        if (filter.registrations.isNotEmpty &&
            !filter.registrations.contains(item.registration)) {
          return false;
        }
        if (filter.supervisorIds.isNotEmpty &&
            !filter.supervisorIds.contains(item.supervisorId)) {
          return false;
        }
        if (filter.locations.isNotEmpty &&
            !filter.locations.contains(item.location)) {
          return false;
        }
        if (filter.customStartDate != null) {
          final startDay = DateTime(
            filter.customStartDate!.year,
            filter.customStartDate!.month,
            filter.customStartDate!.day,
          );
          if (item.date.isBefore(startDay)) return false;
        }
        if (filter.customEndDate != null) {
          final endDay = DateTime(
            filter.customEndDate!.year,
            filter.customEndDate!.month,
            filter.customEndDate!.day,
            23,
            59,
            59,
          );
          if (item.date.isAfter(endDay)) return false;
        }
        if (filter.hasPhotosFilter == true && item.photos.isEmpty) {
          return false;
        }
        if (filter.hasPhotosFilter == false && item.photos.isNotEmpty) {
          return false;
        }
        if (filter.onlyIncomplete && !item.isIncomplete) {
          return false;
        }
        if (filter.sourceFilter != null &&
            item.source != filter.sourceFilter) {
          return false;
        }
        if (filter.sources.isNotEmpty &&
            !filter.sources.contains(item.source)) {
          return false;
        }
        return true;
      }).toList();

      switch (filter.sortOrder) {
        case ExperienceSortOrder.dateDesc:
          items.sort((a, b) => b.date.compareTo(a.date));
        case ExperienceSortOrder.dateAsc:
          items.sort((a, b) => a.date.compareTo(b.date));
        case ExperienceSortOrder.ataAsc:
          items.sort((a, b) {
            final cmp = a.ataChapter.compareTo(b.ataChapter);
            return cmp != 0 ? cmp : b.date.compareTo(a.date);
          });
      }
    }

    return items;
  }

  Future<ExperienceItemModel?> getLastCreatedExperienceItem() async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT x.*, s.ad_soyad AS supervisor_name
      FROM experience_items x
      LEFT JOIN supervisors s ON s.id = x.supervisor_id
      ORDER BY x.created_at DESC
      LIMIT 1
    ''');
    if (rows.isEmpty) return null;
    return ExperienceItemModel.fromMap(rows.first);
  }

  Future<ExperienceOverviewStats> getExperienceOverviewStats({
    DateTime? now,
  }) async {
    final db = await _databaseService.database;
    final countRows = await db.rawQuery('''
      SELECT ata_chapter, COUNT(*) AS cnt
      FROM experience_items
      GROUP BY ata_chapter
    ''');

    final countsByAta = <String, int>{};
    var total = 0;
    String? topAta;
    var topCount = 0;

    for (final r in countRows) {
      final ata = (r['ata_chapter'] as String).padLeft(2, '0');
      final cnt = (r['cnt'] as int?) ?? 0;
      countsByAta[ata] = cnt;
      total += cnt;
      if (cnt > topCount) {
        topCount = cnt;
        topAta = ata;
      }
    }

    final refNow = now ?? DateTime.now();
    final monthStart = DateTime(refNow.year, refNow.month, 1).toIso8601String();
    final nextMonthStart =
        DateTime(refNow.year, refNow.month + 1, 1).toIso8601String();
    final thisMonthRows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM experience_items
      WHERE date >= ? AND date < ?
    ''', [monthStart, nextMonthStart]);
    final addedThisMonth = (thisMonthRows.first['cnt'] as int?) ?? 0;

    return ExperienceOverviewStats(
      totalItems: total,
      activeChaptersCount: countsByAta.length,
      addedThisMonth: addedThisMonth,
      topChapterAta: topAta,
      topChapterCount: topCount,
      countsByAta: countsByAta,
    );
  }

  Future<ExperienceItemModel> addExperienceItem({
    String? ataChapter,
    String? ataCode,
    required String description,
    DateTime? date,
    DateTime? tarih,
    String? acType,
    String? acModel,
    String? registration,
    String? acReg,
    String supervisorId = '',
    String location = '',
    String? recordRef,
    String? refNo,
    double? durationHours,
    String? note,
    String? notes,
    ExperienceSource source = ExperienceSource.manual,
    Map<String, double> scanFields = const {},
    List<String> photoPaths = const [],
  }) async {
    final resolvedAta = (ataChapter ?? ataCode ?? '00').trim().padLeft(2, '0');
    final resolvedDate = date ?? tarih ?? DateTime.now();
    final resolvedAc = (acType ?? acModel ?? '').trim();
    final resolvedReg = (registration ?? acReg ?? '').trim().toUpperCase();
    final resolvedRef = (recordRef ?? refNo ?? '').trim();
    final resolvedNote = (note ?? notes ?? '').trim();

    final db = await _databaseService.database;
    final now = DateTime.now();
    final id = _generateId('exp');

    await db.transaction((txn) async {
      final model = ExperienceItemModel(
        id: id,
        ataChapter: resolvedAta,
        description: description.trim(),
        date: DateTime(resolvedDate.year, resolvedDate.month, resolvedDate.day),
        acType: resolvedAc,
        registration: resolvedReg,
        supervisorId: supervisorId.trim(),
        location: location.trim().toUpperCase(),
        recordRef: resolvedRef,
        durationHours: durationHours,
        note: resolvedNote,
        source: source,
        scanFields: scanFields,
        createdAt: now,
        updatedAt: now,
      );

      await txn.insert('experience_items', model.toMap());

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.experienceItem,
        ownerId: id,
        photoPaths: photoPaths,
        maxPhotos: 5,
        firstPhotoFromScan: source == ExperienceSource.scan,
      );

      await _recordLookupsInTxn(
        txn,
        location: location,
        acType: resolvedAc,
        registration: resolvedReg,
        supervisorId: supervisorId,
        now: now,
      );
    });

    final all = await getExperienceItems();
    return all.firstWhere((e) => e.id == id);
  }

  Future<ExperienceItemModel> updateExperienceItem({
    required ExperienceItemModel updated,
    required List<String> photoPaths,
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final toSave = updated.copyWith(updatedAt: now);
      await txn.update(
        'experience_items',
        toSave.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );

      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.experienceItem,
        ownerId: updated.id,
        photoPaths: photoPaths,
        maxPhotos: 5,
        firstPhotoFromScan: updated.source == ExperienceSource.scan,
      );

      await _recordLookupsInTxn(
        txn,
        location: updated.location,
        acType: updated.acType,
        registration: updated.registration,
        supervisorId: updated.supervisorId,
        now: now,
      );
    });

    final all = await getExperienceItems();
    return all.firstWhere((e) => e.id == updated.id);
  }

  Future<ExperienceItemModel?> deleteExperienceItem(String itemId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery('''
      SELECT x.*, s.ad_soyad AS supervisor_name
      FROM experience_items x
      LEFT JOIN supervisors s ON s.id = x.supervisor_id
      WHERE x.id = ?
      LIMIT 1
    ''', [itemId]);
    if (rows.isEmpty) return null;

    final photos = await getPhotosForOwner(
      PhotoOwnerType.experienceItem,
      itemId,
    );
    final deleted = ExperienceItemModel.fromMap(rows.first, photos: photos);

    await db.transaction((txn) async {
      await txn.delete(
        'photos',
        where: 'owner_type = ? AND owner_id = ?',
        whereArgs: [PhotoOwnerType.experienceItem.dbKey, itemId],
      );
      await txn.delete(
        'experience_items',
        where: 'id = ?',
        whereArgs: [itemId],
      );
    });

    return deleted;
  }

  Future<void> restoreDeletedExperienceItem(ExperienceItemModel item) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.insert(
        'experience_items',
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _savePhotosInTxn(
        txn,
        ownerType: PhotoOwnerType.experienceItem,
        ownerId: item.id,
        photoPaths: item.photos.map((p) => p.path).toList(),
        maxPhotos: 5,
        firstPhotoFromScan: item.source == ExperienceSource.scan,
      );
    });
  }

  Future<void> _upsertLinkedExperienceFromEntryInTxn(
    Transaction txn, {
    required EntryModel entry,
    required List<String> photoPaths,
    required DateTime now,
  }) async {
    final taskRows = await txn.rawQuery('''
      SELECT t.aciklama, c.ata_no
      FROM tasks t
      INNER JOIN chapters c ON c.id = t.chapter_id
      WHERE t.id = ?
      LIMIT 1
    ''', [entry.taskId]);
    if (taskRows.isEmpty) return;

    final desc = taskRows.first['aciklama'] as String;
    final ataNo = (taskRows.first['ata_no'] as String).padLeft(2, '0');

    final existing = await txn.query(
      'experience_items',
      where: 'logbook_entry_id = ?',
      whereArgs: [entry.id],
      limit: 1,
    );

    final expId = existing.isNotEmpty
        ? (existing.first['id'] as String)
        : 'exp_lb_entry_${entry.id}';

    final model = ExperienceItemModel(
      id: expId,
      ataChapter: ataNo,
      description: desc,
      date: entry.tarih,
      acType: entry.acType,
      registration: entry.registration,
      supervisorId: entry.supervisorId,
      location: entry.location,
      recordRef: entry.kayitRef,
      durationHours: entry.sureSaat,
      maintenanceType: entry.bakimTipi,
      source: ExperienceSource.logbook,
      logbookEntryId: entry.id,
      createdAt: entry.olusturma,
      updatedAt: now,
    );

    await txn.insert(
      'experience_items',
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _savePhotosInTxn(
      txn,
      ownerType: PhotoOwnerType.experienceItem,
      ownerId: expId,
      photoPaths: photoPaths,
      maxPhotos: 5,
    );
  }

  Future<void> _upsertLinkedExperienceFromExtraInTxn(
    Transaction txn, {
    required ExtraTaskModel extra,
    required List<String> photoPaths,
    required DateTime now,
  }) async {
    final existing = await txn.query(
      'experience_items',
      where: 'logbook_extra_id = ?',
      whereArgs: [extra.id],
      limit: 1,
    );

    final expId = existing.isNotEmpty
        ? (existing.first['id'] as String)
        : 'exp_lb_extra_${extra.id}';

    final model = ExperienceItemModel(
      id: expId,
      ataChapter: extra.chapterNo.padLeft(2, '0'),
      description: extra.aciklama,
      date: extra.tarih,
      acType: extra.acType,
      registration: extra.registration,
      supervisorId: extra.supervisorId,
      location: extra.location,
      recordRef: extra.kayitRef,
      durationHours: extra.sureSaat,
      maintenanceType: extra.bakimTipi,
      source: ExperienceSource.logbook,
      logbookExtraId: extra.id,
      createdAt: extra.olusturma,
      updatedAt: now,
    );

    await txn.insert(
      'experience_items',
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _savePhotosInTxn(
      txn,
      ownerType: PhotoOwnerType.experienceItem,
      ownerId: expId,
      photoPaths: photoPaths,
      maxPhotos: 5,
    );
  }

  /// Section 5.4: Returns the count of existing Logbook records (entries + extra tasks)
  /// that have not yet been synced into `experience_items`.
  Future<int> countUnsyncedLogbookRecords([String? logbookId]) async {
    final db = await _databaseService.database;
    final entryRes = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM entries e
      WHERE (? IS NULL OR e.logbook_id = ?) AND NOT EXISTS (
        SELECT 1 FROM experience_items x WHERE x.logbook_entry_id = e.id
      )
    ''', [logbookId, logbookId]);
    final extraRes = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM extra_tasks et
      WHERE (? IS NULL OR et.logbook_id = ?) AND NOT EXISTS (
        SELECT 1 FROM experience_items x WHERE x.logbook_extra_id = et.id
      )
    ''', [logbookId, logbookId]);
    final c1 = (entryRes.first['cnt'] as int?) ?? 0;
    final c2 = (extraRes.first['cnt'] as int?) ?? 0;
    return c1 + c2;
  }

  /// Section 5.4: Bulk-imports all unsynced Logbook entries and extra tasks into Experience
  /// without duplicates (< 5 seconds for 500 records).
  Future<int> syncExistingLogbookRecordsToExperience([
    String? logbookId,
  ]) async {
    final db = await _databaseService.database;
    final now = DateTime.now();
    var syncedCount = 0;

    final entryPhotosMap = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.entry,
    );
    final extraPhotosMap = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.extraTask,
    );

    await db.transaction((txn) async {
      final unsyncedEntries = await txn.rawQuery('''
        SELECT e.*
        FROM entries e
        WHERE (? IS NULL OR e.logbook_id = ?) AND NOT EXISTS (
          SELECT 1 FROM experience_items x WHERE x.logbook_entry_id = e.id
        )
      ''', [logbookId, logbookId]);

      for (final row in unsyncedEntries) {
        final entry = EntryModel.fromMap(row);
        final photos = (entryPhotosMap[entry.id] ?? const [])
            .map((p) => p.dosyaYolu)
            .toList();
        await _upsertLinkedExperienceFromEntryInTxn(
          txn,
          entry: entry,
          photoPaths: photos,
          now: now,
        );
        syncedCount++;
      }

      final unsyncedExtras = await txn.rawQuery('''
        SELECT et.*
        FROM extra_tasks et
        WHERE (? IS NULL OR et.logbook_id = ?) AND NOT EXISTS (
          SELECT 1 FROM experience_items x WHERE x.logbook_extra_id = et.id
        )
      ''', [logbookId, logbookId]);

      for (final row in unsyncedExtras) {
        final extra = ExtraTaskModel.fromMap(row);
        final photos = (extraPhotosMap[extra.id] ?? const [])
            .map((p) => p.dosyaYolu)
            .toList();
        await _upsertLinkedExperienceFromExtraInTxn(
          txn,
          extra: extra,
          photoPaths: photos,
          now: now,
        );
        syncedCount++;
      }
    });

    return syncedCount;
  }

  // ===========================================================================
  // UNIFIED RECORDS FOR LOGBOOK "KAYITLARIM" SCREEN (SECTION 8.9)
  // ===========================================================================

  Future<List<UnifiedRecordItem>> getAllUnifiedRecords({
    required String logbookId,
    required String catalogCode,
  }) async {
    final db = await _databaseService.database;
    final chapters = await getChapters(catalogCode);
    final chapterById = {for (final c in chapters) c.id: c};
    final tasks = await getTasksForCatalog(catalogCode);
    final taskById = {for (final t in tasks) t.id: t};

    final entryRows = await db.rawQuery('''
      SELECT e.*, s.ad_soyad AS supervisor_name
      FROM entries e
      LEFT JOIN supervisors s ON s.id = e.supervisor_id
      WHERE e.logbook_id = ?
      ORDER BY e.tarih DESC, e.olusturma DESC
    ''', [logbookId]);

    final photosByEntryId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.entry,
    );

    final items = <UnifiedRecordItem>[];
    for (final row in entryRows) {
      final id = row['id'] as String;
      final entry = EntryModel.fromMap(
        row,
        photos: photosByEntryId[id] ?? const [],
      );
      final task = taskById[entry.taskId];
      final chapter = task != null ? chapterById[task.chapterId] : null;
      items.add(
        UnifiedRecordItem(
          isExtraTask: false,
          entry: entry,
          task: task,
          chapter: chapter,
        ),
      );
    }

    final extras = await getExtraTasks(logbookId);
    for (final ex in extras) {
      items.add(
        UnifiedRecordItem(
          isExtraTask: true,
          extraTask: ex,
        ),
      );
    }

    items.sort((a, b) => b.tarih.compareTo(a.tarih));
    return items;
  }

  // ===========================================================================
  // SUPERVISORS (SHARED BETWEEN LOGBOOK & EXPERIENCE)
  // ===========================================================================

  Future<List<SupervisorModel>> getSupervisors() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'supervisors',
      orderBy: 'son_kullanim DESC, ad_soyad ASC',
    );
    return rows.map(SupervisorModel.fromMap).toList();
  }

  Future<SupervisorModel> getOrCreateSupervisor(String fullName) async {
    final sanitized = LookupSanitizer.sanitizeSupervisorName(fullName);
    if (sanitized == null) {
      throw ArgumentError.value(
        fullName,
        'fullName',
        'Geçersiz veya kara listedeki onaylayıcı adı.',
      );
    }
    final db = await _databaseService.database;
    final existing = await db.query(
      'supervisors',
      where: 'LOWER(ad_soyad) = ?',
      whereArgs: [sanitized.toLowerCase()],
      limit: 1,
    );
    final now = DateTime.now();
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as String;
      await db.update(
        'supervisors',
        {'son_kullanim': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
      return SupervisorModel(
        id: id,
        adSoyad: existing.first['ad_soyad'] as String,
        sonKullanim: now,
      );
    }

    final id = _generateId('sup');
    final sup = SupervisorModel(id: id, adSoyad: sanitized, sonKullanim: now);
    await db.insert('supervisors', sup.toMap());
    await _pruneExcessUnreferencedSupervisors(db);
    return sup;
  }

  /// Excel içe aktarma veya otomatik kayıtta kara liste/başlık metinlerini sessizce eler.
  Future<SupervisorModel?> getOrCreateValidSupervisor(String fullName) async {
    final sanitized = LookupSanitizer.sanitizeSupervisorName(fullName);
    if (sanitized == null) return null;
    return getOrCreateSupervisor(sanitized);
  }

  Future<void> _pruneExcessUnreferencedSupervisors(DatabaseExecutor db) async {
    final supRows = await db.query(
      'supervisors',
      columns: ['id'],
      orderBy: 'son_kullanim DESC, ad_soyad ASC',
    );
    if (supRows.length <= LookupSanitizer.maxQuickPickItems) return;

    final referencedIds = <String>{};
    for (final tbl in const ['entries', 'extra_tasks', 'experience_items']) {
      final refs = await db.rawQuery(
        "SELECT DISTINCT supervisor_id FROM $tbl WHERE supervisor_id IS NOT NULL AND supervisor_id != ''",
      );
      for (final r in refs) {
        final sid = r['supervisor_id'] as String?;
        if (sid != null && sid.isNotEmpty) referencedIds.add(sid);
      }
    }

    for (var i = LookupSanitizer.maxQuickPickItems; i < supRows.length; i++) {
      final sid = supRows[i]['id'] as String?;
      if (sid != null && sid.isNotEmpty && !referencedIds.contains(sid)) {
        await db.delete('supervisors', where: 'id = ?', whereArgs: [sid]);
      }
    }
  }

  Future<bool> renameSupervisor(String id, String newName) async {
    final sanitized = LookupSanitizer.sanitizeSupervisorName(newName);
    if (sanitized == null) return false;
    final db = await _databaseService.database;
    await db.update(
      'supervisors',
      {'ad_soyad': sanitized},
      where: 'id = ?',
      whereArgs: [id],
    );
    return true;
  }

  Future<void> mergeSupervisors({
    required String sourceSupervisorId,
    required String targetSupervisorId,
  }) async {
    if (sourceSupervisorId == targetSupervisorId) return;
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.update(
        'entries',
        {'supervisor_id': targetSupervisorId},
        where: 'supervisor_id = ?',
        whereArgs: [sourceSupervisorId],
      );
      await txn.update(
        'extra_tasks',
        {'supervisor_id': targetSupervisorId},
        where: 'supervisor_id = ?',
        whereArgs: [sourceSupervisorId],
      );
      await txn.update(
        'experience_items',
        {'supervisor_id': targetSupervisorId},
        where: 'supervisor_id = ?',
        whereArgs: [sourceSupervisorId],
      );
      await txn.delete(
        'supervisors',
        where: 'id = ?',
        whereArgs: [sourceSupervisorId],
      );
    });
  }

  Future<void> deleteSupervisor(String id) async {
    final db = await _databaseService.database;
    await db.delete('supervisors', where: 'id = ?', whereArgs: [id]);
  }

  // ===========================================================================
  // LOOKUPS (SHARED BETWEEN LOGBOOK & EXPERIENCE)
  // ===========================================================================

  Future<List<LookupModel>> getLookups(
    LookupType type, {
    int limit = LookupSanitizer.maxQuickPickItems,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'lookups',
      where: 'tur = ?',
      whereArgs: [type.dbKey],
      orderBy: 'son_kullanim DESC, id DESC',
      limit: limit,
    );
    return rows.map(LookupModel.fromMap).toList();
  }

  Future<void> cleanupPollutedLookupsAndSupervisors() async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await DatabaseService.cleanupPollutedLookupsAndSupervisors(txn);
    });
  }

  Future<void> _upsertValidLookupInTxn(
    DatabaseExecutor db,
    LookupType type,
    String value,
    String nowIso,
  ) async {
    final cleaned = LookupSanitizer.sanitizeLookup(type, value);
    if (cleaned == null) return;

    await db.delete(
      'lookups',
      where: 'tur = ? AND LOWER(deger) = ? AND deger != ?',
      whereArgs: [type.dbKey, cleaned.toLowerCase(), cleaned],
    );
    await db.insert(
      'lookups',
      {
        'tur': type.dbKey,
        'deger': cleaned,
        'son_kullanim': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.rawDelete(
      '''
      DELETE FROM lookups
      WHERE tur = ? AND id NOT IN (
        SELECT id FROM lookups
        WHERE tur = ?
        ORDER BY son_kullanim DESC, id DESC
        LIMIT ?
      )
      ''',
      [type.dbKey, type.dbKey, LookupSanitizer.maxQuickPickItems],
    );
  }

  Future<void> addOrUpdateLookup(LookupType type, String value) async {
    final db = await _databaseService.database;
    await _upsertValidLookupInTxn(
      db,
      type,
      value,
      DateTime.now().toIso8601String(),
    );
  }

  Future<bool> updateLookupValue(int id, String newValue) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'lookups',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final type = LookupType.fromKey(rows.first['tur'] as String);
    final cleaned = LookupSanitizer.sanitizeLookup(type, newValue);
    if (cleaned == null) return false;

    await db.transaction((txn) async {
      await txn.delete(
        'lookups',
        where: 'tur = ? AND LOWER(deger) = ? AND id != ?',
        whereArgs: [type.dbKey, cleaned.toLowerCase(), id],
      );
      await txn.update(
        'lookups',
        {
          'deger': cleaned,
          'son_kullanim': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    return true;
  }

  Future<void> deleteLookup(int id) async {
    final db = await _databaseService.database;
    await db.delete('lookups', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _recordLookupsInTxn(
    Transaction txn, {
    required String location,
    required String acType,
    required String registration,
    required String supervisorId,
    required DateTime now,
  }) async {
    final nowIso = now.toIso8601String();
    await _upsertValidLookupInTxn(txn, LookupType.location, location, nowIso);
    await _upsertValidLookupInTxn(txn, LookupType.acType, acType, nowIso);
    await _upsertValidLookupInTxn(
      txn,
      LookupType.registration,
      registration,
      nowIso,
    );
    if (supervisorId.isNotEmpty) {
      await txn.update(
        'supervisors',
        {'son_kullanim': nowIso},
        where: 'id = ?',
        whereArgs: [supervisorId],
      );
    }
  }

  // ===========================================================================
  // PROFILE & TRAINING INFO
  // ===========================================================================

  Future<ProfileModel> getProfile() async {
    final db = await _databaseService.database;
    final rows = await db.query('profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return const ProfileModel();
    return ProfileModel.fromMap(rows.first);
  }

  Future<void> saveProfile(ProfileModel profile) async {
    final db = await _databaseService.database;
    await db.insert(
      'profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<TrainingInfoModel> getTrainingInfo(String logbookId) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'training_info',
      where: 'logbook_id = ?',
      whereArgs: [logbookId],
      limit: 1,
    );
    if (rows.isEmpty) return TrainingInfoModel(logbookId: logbookId);
    return TrainingInfoModel.fromMap(rows.first);
  }

  Future<void> saveTrainingInfo(TrainingInfoModel info) async {
    final db = await _databaseService.database;
    await db.insert(
      'training_info',
      info.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getMissingCoverFields(String logbookId) async {
    final profile = await getProfile();
    final training = await getTrainingInfo(logbookId);
    final missing = <String>[];

    if (profile.adSoyad.trim().isEmpty) missing.add('Ad soyad');
    if (profile.dogumTarihi == null) missing.add('Doğum tarihi');
    if (profile.lisansNo.trim().isEmpty) missing.add('Lisans no');
    if (training.kurulus.trim().isEmpty) missing.add('Bakım kuruluşu');
    if (training.onayNo.trim().isEmpty) missing.add('Onay no');
    if (training.location.trim().isEmpty) missing.add('Kuruluş location');
    if (training.baslangicTarihi == null) missing.add('Eğitim başlangıç tarihi');
    if (training.bitisTarihi == null) missing.add('Eğitim bitiş tarihi');

    return missing;
  }

  // ===========================================================================
  // DRAFTS, RECENT CHAPTERS & APP SETTINGS
  // ===========================================================================

  Future<TaskDraftModel?> getDraft({
    required String logbookId,
    required String taskKey,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'drafts',
      where: 'task_key = ? AND logbook_id = ?',
      whereArgs: [taskKey, logbookId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TaskDraftModel.fromMap(rows.first);
  }

  Future<void> saveDraft(TaskDraftModel draft) async {
    final db = await _databaseService.database;
    await db.insert(
      'drafts',
      draft.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteDraft({
    required String logbookId,
    required String taskKey,
  }) async {
    final db = await _databaseService.database;
    await db.delete(
      'drafts',
      where: 'task_key = ? AND logbook_id = ?',
      whereArgs: [taskKey, logbookId],
    );
  }

  Future<List<String>> getRecentChapterIds(String logbookId) async {
    final raw = await getSetting('recent_chapters_$logbookId');
    if (raw == null || raw.isEmpty) return const [];
    return raw.split(',').where((e) => e.isNotEmpty).take(3).toList();
  }

  Future<void> recordRecentChapter(String logbookId, String chapterId) async {
    final current = (await getRecentChapterIds(logbookId)).toList();
    current.remove(chapterId);
    current.insert(0, chapterId);
    final updated = current.take(3).join(',');
    await setSetting('recent_chapters_$logbookId', updated);
  }

  Future<String?> getSetting(String key) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _databaseService.database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastBackupDate() async {
    final val = await getSetting('last_backup_date');
    if (val == null || val.isEmpty) return null;
    return DateTime.tryParse(val);
  }

  Future<int> copyCommonTasksBetweenLogbooks({
    required String sourceLogbookId,
    required String targetLogbookId,
    required String targetCatalogCode,
  }) async {
    final db = await _databaseService.database;
    var copiedCount = 0;

    await db.transaction((txn) async {
      final sourceRows = await txn.rawQuery('''
        SELECT e.*, t.ortak_anahtar
        FROM entries e
        INNER JOIN tasks t ON t.id = e.task_id
        WHERE e.logbook_id = ? AND e.aktif_mi = 1 AND t.ortak_anahtar != ''
      ''', [sourceLogbookId]);

      final targetTasks = await txn.query(
        'tasks',
        where: 'catalog = ?',
        whereArgs: [targetCatalogCode],
      );
      final targetTaskByCommonKey = <String, String>{};
      for (final row in targetTasks) {
        final key = (row['ortak_anahtar'] as String?) ?? '';
        if (key.isNotEmpty) {
          targetTaskByCommonKey[key] = row['id'] as String;
        }
      }

      for (final src in sourceRows) {
        final commonKey = src['ortak_anahtar'] as String;
        final targetTaskId = targetTaskByCommonKey[commonKey];
        if (targetTaskId == null) continue;

        final existingActive = await txn.query(
          'entries',
          where: 'logbook_id = ? AND task_id = ? AND aktif_mi = 1',
          whereArgs: [targetLogbookId, targetTaskId],
          limit: 1,
        );

        final newId = _generateId('entry_copy');
        final now = DateTime.now().toIso8601String();
        await txn.insert('entries', {
          'id': newId,
          'logbook_id': targetLogbookId,
          'task_id': targetTaskId,
          'tarih': src['tarih'],
          'location': src['location'],
          'ac_type': src['ac_type'],
          'registration': src['registration'],
          'kayit_ref': src['kayit_ref'],
          'supervisor_id': src['supervisor_id'],
          'aktif_mi': existingActive.isEmpty ? 1 : 0,
          'olusturma': now,
          'guncelleme': now,
        });
        copiedCount++;
      }
    });

    return copiedCount;
  }

  // ===========================================================================
  // FOLLOW-UP (ARIZA DEFTERİ) CRUD, TIMELINE, LINKS & FILTERS
  // ===========================================================================

  Future<List<FollowUpNoteModel>> getFollowUpNotes({
    FollowUpFilterState? filter,
    DateTime? now,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'followup_notes',
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    if (rows.isEmpty) return const [];

    final photosByNoteId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.followUpNote,
    );

    final timelineRows = await db.query(
      'followup_timeline',
      orderBy: 'date ASC',
    );
    final timelineByNoteId = <String, List<FollowUpTimelineEvent>>{};
    for (final r in timelineRows) {
      final ev = FollowUpTimelineEvent.fromMap(r);
      timelineByNoteId.putIfAbsent(ev.noteId, () => []).add(ev);
    }

    final linkRows = await db.query('followup_links');
    final linksByNoteId = <String, List<FollowUpRecordLink>>{};
    for (final r in linkRows) {
      final lnk = FollowUpRecordLink.fromMap(r);
      linksByNoteId.putIfAbsent(lnk.noteId, () => []).add(lnk);
    }

    final all = <FollowUpNoteModel>[];
    for (final r in rows) {
      final id = r['id'] as String;
      all.add(
        FollowUpNoteModel.fromMap(
          r,
          photos: photosByNoteId[id] ?? const [],
          timeline: timelineByNoteId[id] ?? const [],
          links: linksByNoteId[id] ?? const [],
        ),
      );
    }

    if (filter == null) return all;

    final filtered =
        all.where((n) => filter.matches(n, now: now)).toList();

    filtered.sort((a, b) {
      // Sabitlenen notlar her sıralamada en üstte kalır
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      switch (filter.sortOrder) {
        case FollowUpSortOrder.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case FollowUpSortOrder.createdDesc:
          return b.createdAt.compareTo(a.createdAt);
        case FollowUpSortOrder.followUpDateAsc:
          final ad = a.followUpDate;
          final bd = b.followUpDate;
          if (ad == null && bd == null) {
            return b.updatedAt.compareTo(a.updatedAt);
          }
          if (ad == null) return 1;
          if (bd == null) return -1;
          return ad.compareTo(bd);
        case FollowUpSortOrder.ataAsc:
          final ac = a.ataChapter.isEmpty ? 'ZZZ' : a.ataChapter;
          final bc = b.ataChapter.isEmpty ? 'ZZZ' : b.ataChapter;
          final cmp = ac.compareTo(bc);
          if (cmp != 0) return cmp;
          return b.updatedAt.compareTo(a.updatedAt);
      }
    });

    return filtered;
  }

  Future<FollowUpNoteModel?> getFollowUpNoteById(String id) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'followup_notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final photosByNoteId = await _getEntryPhotosMapForOwnerType(
      PhotoOwnerType.followUpNote,
    );
    final timelineRows = await db.query(
      'followup_timeline',
      where: 'note_id = ?',
      whereArgs: [id],
      orderBy: 'date ASC',
    );
    final linkRows = await db.query(
      'followup_links',
      where: 'note_id = ?',
      whereArgs: [id],
    );

    return FollowUpNoteModel.fromMap(
      rows.first,
      photos: photosByNoteId[id] ?? const [],
      timeline: timelineRows.map(FollowUpTimelineEvent.fromMap).toList(),
      links: linkRows.map(FollowUpRecordLink.fromMap).toList(),
    );
  }

  Future<FollowUpNoteModel> saveFollowUpNote({
    String? existingId,
    required String title,
    FollowUpNoteType noteType = FollowUpNoteType.fault,
    FollowUpStatus status = FollowUpStatus.open,
    required DateTime date,
    String ataChapter = '',
    String acType = '',
    String registration = '',
    String station = '',
    List<String> faultMessages = const [],
    String symptom = '',
    String cause = '',
    String solution = '',
    List<FollowUpReferenceItem> references = const [],
    List<FollowUpPartItem> parts = const [],
    List<String> tags = const [],
    List<String> photoPaths = const [],
    DateTime? followUpDate,
    List<({FollowUpLinkTargetType targetType, String targetId, String targetLabel})>
        links = const [],
    bool isPinned = false,
  }) async {
    final db = await _databaseService.database;
    final now = DateTime.now();
    final id = existingId ?? _generateId('fup');

    FollowUpNoteModel? previous;
    if (existingId != null) {
      previous = await getFollowUpNoteById(existingId);
    }

    // ATA chapter adını indeksleme için bul
    String ataName = '';
    final baseAta = ataChapter.trim().length >= 2
        ? ataChapter.trim().substring(0, 2)
        : ataChapter.trim();
    if (baseAta.isNotEmpty) {
      final ataRow = await db.query(
        'ata_chapters',
        where: 'ata_no = ?',
        whereArgs: [baseAta],
        limit: 1,
      );
      if (ataRow.isNotEmpty) {
        ataName = ataRow.first['ad'] as String? ?? '';
      }
    }

    // En fazla 5 fotoğraf sınırı
    final cappedPhotos = photoPaths.take(5).toList();

    final cleanTags = tags
        .map((t) => t.trim().replaceAll(RegExp(r'^#+'), ''))
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();

    final cleanMessages = faultMessages
        .map((m) => m.trim())
        .where((m) => m.isNotEmpty)
        .toList();

    final draftModel = FollowUpNoteModel(
      id: id,
      title: title.trim(),
      noteType: noteType,
      status: status,
      date: date,
      ataChapter: ataChapter.trim(),
      acType: acType.trim(),
      registration: registration.trim().toUpperCase(),
      station: station.trim().toUpperCase(),
      faultMessages: cleanMessages,
      symptom: symptom.trim(),
      cause: cause.trim(),
      solution: solution.trim(),
      references: references,
      parts: parts,
      tags: cleanTags,
      followUpDate: followUpDate,
      isPinned: isPinned,
      createdAt: previous?.createdAt ?? now,
      updatedAt: now,
    );

    final indexed = FollowUpSearchEngine.buildIndexedColumns(
      draftModel,
      ataChapterName: ataName,
    );

    await db.transaction((txn) async {
      await txn.insert(
        'followup_notes',
        draftModel.toMap(
          searchTextNorm: indexed.searchTextNorm,
          searchCodesNorm: indexed.searchCodesNorm,
        ),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      try {
        await txn.delete('followup_fts', where: 'note_id = ?', whereArgs: [id]);
        await txn.insert('followup_fts', {
          'note_id': id,
          'search_text_norm': indexed.searchTextNorm,
          'search_codes_norm': indexed.searchCodesNorm,
        });
      } catch (_) {}

      // Fotoğraflar
      await txn.delete(
        'photos',
        where: 'owner_type = ? AND owner_id = ?',
        whereArgs: [PhotoOwnerType.followUpNote.dbKey, id],
      );
      for (var i = 0; i < cappedPhotos.length; i++) {
        await txn.insert(
          'photos',
          {
            'id': _generateId('fup_ph'),
            'owner_type': PhotoOwnerType.followUpNote.dbKey,
            'owner_id': id,
            'path': cappedPhotos[i],
            'sira': i + 1,
            'from_scan': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // Bağlantılar
      if (existingId == null || links.isNotEmpty) {
        await txn.delete(
          'followup_links',
          where: 'note_id = ?',
          whereArgs: [id],
        );
        for (final lnk in links) {
          await txn.insert(
            'followup_links',
            {
              'id': _generateId('fup_lnk'),
              'note_id': id,
              'target_type': lnk.targetType.code,
              'target_id': lnk.targetId,
              'target_label': lnk.targetLabel,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      // Zaman çizelgesi: ilk oluşturma veya durum değişikliği
      if (previous == null) {
        await txn.insert('followup_timeline', {
          'id': _generateId('fup_tl'),
          'note_id': id,
          'date': now.toIso8601String(),
          'message': 'Not oluşturuldu',
          'status_after': noteType == FollowUpNoteType.fault ? status.code : null,
        });
      } else if (previous.status != status &&
          noteType == FollowUpNoteType.fault) {
        await txn.insert('followup_timeline', {
          'id': _generateId('fup_tl'),
          'note_id': id,
          'date': now.toIso8601String(),
          'message':
              'Durum güncellendi: ${status.label(isTr: true)}',
          'status_after': status.code,
        });
      }

      // Son kullanılan geçerli değerleri lookups tablosuna kaydet (kara liste + maks. 5 sınırıyla)
      final nowIso = now.toIso8601String();
      await _upsertValidLookupInTxn(txn, LookupType.location, station, nowIso);
      await _upsertValidLookupInTxn(txn, LookupType.acType, acType, nowIso);
      await _upsertValidLookupInTxn(
        txn,
        LookupType.registration,
        registration,
        nowIso,
      );
    });

    return (await getFollowUpNoteById(id))!;
  }

  Future<FollowUpNoteModel?> addFollowUpTimelineEvent({
    required String noteId,
    required String message,
    FollowUpStatus? statusAfter,
    DateTime? date,
  }) async {
    final db = await _databaseService.database;
    final now = date ?? DateTime.now();

    await db.transaction((txn) async {
      await txn.insert('followup_timeline', {
        'id': _generateId('fup_tl'),
        'note_id': noteId,
        'date': now.toIso8601String(),
        'message': message.trim(),
        'status_after': statusAfter?.code,
      });

      final updateMap = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (statusAfter != null) {
        updateMap['status'] = statusAfter.code;
      }
      await txn.update(
        'followup_notes',
        updateMap,
        where: 'id = ?',
        whereArgs: [noteId],
      );
    });

    return getFollowUpNoteById(noteId);
  }

  Future<FollowUpNoteModel?> updateFollowUpStatus({
    required String noteId,
    required FollowUpStatus newStatus,
    String? timelineNote,
  }) async {
    final msg = (timelineNote != null && timelineNote.trim().isNotEmpty)
        ? timelineNote.trim()
        : 'Durum değiştirildi: ${newStatus.label(isTr: true)}';
    return addFollowUpTimelineEvent(
      noteId: noteId,
      message: msg,
      statusAfter: newStatus,
    );
  }

  Future<FollowUpNoteModel?> snoozeFollowUpDate({
    required String noteId,
    int days = 3,
    DateTime? fromDate,
  }) async {
    final db = await _databaseService.database;
    final note = await getFollowUpNoteById(noteId);
    if (note == null) return null;

    final base = fromDate ?? note.followUpDate ?? DateTime.now();
    final nextDate = DateTime(base.year, base.month, base.day)
        .add(Duration(days: days));
    final now = DateTime.now();

    await db.transaction((txn) async {
      await txn.update(
        'followup_notes',
        {
          'follow_up_date': nextDate.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [noteId],
      );
      await txn.insert('followup_timeline', {
        'id': _generateId('fup_tl'),
        'note_id': noteId,
        'date': now.toIso8601String(),
        'message': 'Takip tarihi $days gün ertelendi',
        'status_after': null,
      });
    });

    return getFollowUpNoteById(noteId);
  }

  Future<FollowUpNoteModel?> toggleFollowUpPin(String noteId) async {
    final db = await _databaseService.database;
    final note = await getFollowUpNoteById(noteId);
    if (note == null) return null;
    final nextPinned = !note.isPinned;
    await db.update(
      'followup_notes',
      {
        'is_pinned': nextPinned ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [noteId],
    );
    return getFollowUpNoteById(noteId);
  }

  Future<DeletedFollowUpNoteSnapshot?> deleteFollowUpNote(String noteId) async {
    final existing = await getFollowUpNoteById(noteId);
    if (existing == null) return null;

    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.delete(
        'photos',
        where: 'owner_type = ? AND owner_id = ?',
        whereArgs: [PhotoOwnerType.followUpNote.dbKey, noteId],
      );
      await txn.delete(
        'followup_timeline',
        where: 'note_id = ?',
        whereArgs: [noteId],
      );
      await txn.delete(
        'followup_links',
        where: 'note_id = ?',
        whereArgs: [noteId],
      );
      try {
        await txn.delete(
          'followup_fts',
          where: 'note_id = ?',
          whereArgs: [noteId],
        );
      } catch (_) {}
      await txn.delete(
        'followup_notes',
        where: 'id = ?',
        whereArgs: [noteId],
      );
    });

    return DeletedFollowUpNoteSnapshot(existing);
  }

  Future<void> undoDeleteFollowUpNote(
    DeletedFollowUpNoteSnapshot snapshot,
  ) async {
    final n = snapshot.note;
    final db = await _databaseService.database;
    final indexed = FollowUpSearchEngine.buildIndexedColumns(n);

    await db.transaction((txn) async {
      await txn.insert(
        'followup_notes',
        n.toMap(
          searchTextNorm: indexed.searchTextNorm,
          searchCodesNorm: indexed.searchCodesNorm,
        ),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      try {
        await txn.insert('followup_fts', {
          'note_id': n.id,
          'search_text_norm': indexed.searchTextNorm,
          'search_codes_norm': indexed.searchCodesNorm,
        });
      } catch (_) {}
      for (final p in n.photos) {
        await txn.insert(
          'photos',
          {
            'id': p.id,
            'owner_type': PhotoOwnerType.followUpNote.dbKey,
            'owner_id': n.id,
            'path': p.dosyaYolu,
            'sira': p.sira,
            'from_scan': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final tl in n.timeline) {
        await txn.insert(
          'followup_timeline',
          tl.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final lnk in n.links) {
        await txn.insert(
          'followup_links',
          lnk.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<FollowUpNoteModel>> getFollowUpNotesForTarget({
    required FollowUpLinkTargetType targetType,
    required String targetId,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'followup_links',
      where: 'target_type = ? AND target_id = ?',
      whereArgs: [targetType.code, targetId],
    );
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r['note_id'] as String).toSet();
    final notes = <FollowUpNoteModel>[];
    for (final id in ids) {
      final n = await getFollowUpNoteById(id);
      if (n != null) notes.add(n);
    }
    return notes;
  }

  Future<List<FollowUpSavedFilter>> getFollowUpSavedFilters({
    bool isTr = true,
  }) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'followup_saved_filters',
      orderBy: 'sira ASC',
    );
    return [
      ...FollowUpSavedFilter.builtInPresets(isTr: isTr),
      ...rows.map(FollowUpSavedFilter.fromMap),
    ];
  }

  Future<FollowUpSavedFilter> saveFollowUpFilter({
    required String name,
    required FollowUpFilterState filter,
  }) async {
    final db = await _databaseService.database;
    final saved = FollowUpSavedFilter(
      id: _generateId('fup_flt'),
      name: name.trim(),
      filter: filter,
      isBuiltIn: false,
      sira: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(
      'followup_saved_filters',
      saved.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return saved;
  }

  Future<void> deleteFollowUpSavedFilter(String id) async {
    final db = await _databaseService.database;
    await db.delete(
      'followup_saved_filters',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<String>> getFollowUpRecentSearches() async {
    final raw = await getSetting('followup_recent_searches');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .take(10)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<List<String>> recordFollowUpSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return getFollowUpRecentSearches();
    final current = (await getFollowUpRecentSearches()).toList();
    current.removeWhere((item) => item.toLowerCase() == q.toLowerCase());
    current.insert(0, q);
    final updated = current.take(10).toList();
    await setSetting('followup_recent_searches', jsonEncode(updated));
    return updated;
  }

  Future<void> clearFollowUpRecentSearches() async {
    await setSetting('followup_recent_searches', '[]');
  }

  Future<FollowUpDraftModel?> getFollowUpDraft() async {
    final raw = await getSetting('followup_note_draft');
    return FollowUpDraftModel.fromJsonString(raw);
  }

  Future<void> saveFollowUpDraft(FollowUpDraftModel? draft) async {
    if (draft == null || !draft.hasContent) {
      await setSetting('followup_note_draft', '');
    } else {
      await setSetting('followup_note_draft', draft.toJsonString());
    }
  }
}
