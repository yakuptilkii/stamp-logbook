import 'dart:ui';

enum AppLanguagePreference {
  system('system'),
  tr('tr'),
  en('en');

  final String code;
  const AppLanguagePreference(this.code);

  Locale resolveLocale([String? deviceLanguageCode]) {
    if (this == AppLanguagePreference.tr) return const Locale('tr');
    if (this == AppLanguagePreference.en) return const Locale('en');
    final code =
        (deviceLanguageCode ?? PlatformDispatcher.instance.locale.languageCode)
            .toLowerCase();
    return code == 'en' ? const Locale('en') : const Locale('tr');
  }

  static AppLanguagePreference fromCode(String? code) {
    return switch (code) {
      'tr' => AppLanguagePreference.tr,
      'en' => AppLanguagePreference.en,
      _ => AppLanguagePreference.system,
    };
  }
}

class AppStrings {
  final String localeCode; // 'tr' or 'en'

  const AppStrings(this.localeCode);

  bool get isTr => localeCode == 'tr';
  bool get isEn => localeCode != 'tr';

  static AppStrings resolve(
    AppLanguagePreference pref, {
    Locale? platformLocale,
  }) {
    if (pref == AppLanguagePreference.tr) return const AppStrings('tr');
    if (pref == AppLanguagePreference.en) return const AppStrings('en');
    final sys = platformLocale ?? PlatformDispatcher.instance.locale;
    if (sys.languageCode.toLowerCase() == 'tr') {
      return const AppStrings('tr');
    }
    return const AppStrings('en');
  }

  // Section 1 & 2 — Identity
  String get storeName =>
      isTr ? 'STAMP - Logbook Takibi' : 'STAMP - Logbook Tracker';
  String get storeAppTitle => storeName;
  String get appName => 'STAMP';
  String get webAddress => 'stamplogbook.app';
  String get websiteUrl => webAddress;
  String get copyrightLine => isTr
      ? '© 2026 STAMP. Tüm hakları saklıdır.'
      : '© 2026 STAMP. All rights reserved.';

  // Section 3 — First Launch (Welcome & Category)
  String get welcomeTitle =>
      isTr ? 'STAMP\'a hoş geldin' : 'Welcome to STAMP';
  String get welcomeSubtitle => isTr
      ? 'Uçak bakım deneyim ve logbook kayıtların tek yerde.'
      : 'Your aircraft maintenance experience and logbook in one place.';
  String get continueBtn => isTr ? 'Devam et' : 'Continue';
  String get continueText => continueBtn;

  String get chooseCategoryTitle =>
      isTr ? 'Hangi lisans kategorisindesin?' : 'What is your licence category?';
  String get selectCategoryTitle => chooseCategoryTitle;
  String get b1CardTitle => isTr
      ? 'B1 — Mekanik (B1.1 – B1.4)'
      : 'B1 — Mechanical (B1.1 – B1.4)';
  String get b1Subtitle => b1CardTitle;
  String get b2CardTitle =>
      isTr ? 'B2 — Aviyonik / Avionics' : 'B2 — Avionics';
  String get b2Subtitle => b2CardTitle;
  String get categoryBottomNote => isTr
      ? 'B1 ve B2 lisanslarının doldurması gereken logbook\'lar farklıdır. Seçimine göre doğru iş listesini hazırlıyoruz. Bunu sonra Ayarlar\'dan değiştirebilirsin.'
      : 'B1 and B2 licences require different logbooks. We prepare the right task list for your choice. You can change it later in Settings.';

  // Section 4 — Home Screen (Ana Sayfa)
  String get moduleLogbookTitle => 'Logbook';
  String get moduleLogbookDesc =>
      isTr ? 'SHGM / EASA görev kataloğu takibi' : 'SHGM / EASA task catalog tracker';
  String get moduleExperienceTitle => 'Experience';
  String get moduleExperienceDesc =>
      isTr ? 'Yaptığın tüm bakım işlerini kaydet' : 'Record every maintenance task you perform';
  String get moduleOjtTitle => 'OJT Logbook';
  String get moduleOjtDesc =>
      isTr ? 'Tip eğitimi iş başı kayıtları' : 'On-the-Job Training task records';

  String get homeLogbookNoteB1 =>
      isTr ? 'B1.1 lisansı için' : 'For B1.1 licence';
  String get homeLogbookNoteB2 =>
      isTr ? 'B2 lisansı için' : 'For B2 licence';
  String get homeExperienceNote =>
      isTr ? 'Yaptığın tüm işleri kaydet' : 'Record every task you do';
  String get homeOjtNote => isTr ? 'OJT eğitimi için' : 'For OJT training';
  String get comingSoon => isTr ? 'Yakında' : 'Coming soon';
  String get b2ComingSoonSnack =>
      isTr ? 'B2 Logbook yakında geliyor' : 'B2 Logbook is coming soon';
  String get b2LogbookComingSoonMsg => b2ComingSoonSnack;
  String get ojtComingSoonSnack =>
      isTr ? 'OJT Logbook yakında geliyor.' : 'OJT Logbook is coming soon.';
  String get ojtComingSoonMsg => ojtComingSoonSnack;

  String logbookStatusLine(int pct, int completed, int total) => isTr
      ? '%$pct · $completed / $total iş'
      : '$pct% · $completed / $total tasks';

  String experienceStatusLine(int count, String? lastDateStr) {
    if (count == 0) {
      return isTr ? 'Henüz item yok' : 'No items yet';
    }
    if (lastDateStr != null && lastDateStr.isNotEmpty) {
      return isTr
          ? '$count item · son: $lastDateStr'
          : '$count items · last: $lastDateStr';
    }
    return isTr ? '$count item' : '$count items';
  }

  // Navigation Tabs
  String get tabAddWork => isTr ? 'İş Ekle' : 'Add';
  String get tabProgress => isTr ? 'İlerleme' : 'Progress';
  String get tabOverview => isTr ? 'Takip' : 'Overview';
  String get tabMyRecords => isTr ? 'Kayıtlarım' : 'Records';
  String get tabRecords => tabMyRecords;
  String get tabLogbookExport => isTr ? 'Defter' : 'Logbook';
  String get tabExport => isTr ? 'Çıktı' : 'Export';
  String get settingsTitle => isTr ? 'Ayarlar' : 'Settings';

  // Section 5 & 6 — Experience & Scanning
  String get manualAddBtn => isTr ? 'Manuel ekle' : 'Add manually';
  String get manualAdd => manualAddBtn;
  String get scanBtn => isTr ? 'Tara' : 'Scan';
  String get scanCard => scanBtn;
  String get cameraOption => isTr ? 'Kamera' : 'Camera';
  String get galleryOption => isTr ? 'Galeriden seç' : 'Choose from gallery';
  String get scanningIndicator => isTr ? 'Taranıyor…' : 'Scanning…';
  String get scannedBadge => isTr ? 'Tarandı' : 'Scanned';
  String get checkFieldHint => isTr ? 'Kontrol et' : 'Check';
  String get incompleteBadge => isTr ? 'Eksik' : 'Incomplete';
  String get logbookSourceBadge => 'Logbook';
  String get emptyExperienceText => isTr
      ? 'Henüz item yok. İlk işini ekle ya da bir task card tara.'
      : 'No items yet. Add your first task or scan a task card.';

  String get groupToday => isTr ? 'Bugün' : 'Today';
  String get groupThisWeek => isTr ? 'Bu hafta' : 'This week';
  String get groupThisMonth => isTr ? 'Bu ay' : 'This month';
  String get groupOlder => isTr ? 'Daha eski' : 'Older';

  String get savedSuccessTitle => isTr ? 'Kaydedildi ✓' : 'Saved ✓';
  String get savedSuccess => savedSuccessTitle;
  String get alsoAddedToExperience =>
      isTr ? 'Experience\'a da eklendi.' : 'Also added to Experience.';
  String get continueSameDetailsEntry => isTr
      ? 'Aynı detaylarla başka iş ekle'
      : 'Add another task with same details';
  String get continueSameDetailsItem => isTr
      ? 'Aynı detaylarla başka item ekle'
      : 'Add another item with same details';
  String get addAnotherSameDetails => continueSameDetailsItem;
  String get doneBtn => isTr ? 'Bitti' : 'Done';
  String get done => doneBtn;
  String get undoBtn => isTr ? 'Geri al' : 'Undo';
  String get undo => undoBtn;
  String get saveBtn => isTr ? 'Kaydet' : 'Save';
  String get save => saveBtn;
  String get saveChangesBtn =>
      isTr ? 'Değişiklikleri Kaydet' : 'Save Changes';
  String get cancelBtn => isTr ? 'İptal' : 'Cancel';
  String get deleteBtn => isTr ? 'Sil' : 'Delete';
  String get editBtn => isTr ? 'Düzenle' : 'Edit';

  String get editInLogbookBtn =>
      isTr ? 'Logbook\'ta düzenle' : 'Edit in Logbook';
  String get editInLogbook => editInLogbookBtn;
  String get readOnlyLogbookItemInfo => isTr
      ? 'Bu kayıt Logbook modülünden otomatik eklendiği için salt okunurdur.'
      : 'This item is read-only because it is linked from the Logbook module.';

  // Experience Takip (Overview)
  String get hideEmptyChapters =>
      isTr ? 'Boş chapter\'ları gizle' : 'Hide empty chapters';
  String get totalItemsLabel => isTr ? 'Toplam Item' : 'Total Items';
  String get totalItems => totalItemsLabel;
  String get chaptersWithItemsLabel =>
      isTr ? 'Dolu Chapter' : 'Active Chapters';
  String get filledChapters => chaptersWithItemsLabel;
  String get addedThisMonthLabel =>
      isTr ? 'Bu Ay Eklenen' : 'Added This Month';
  String get addedThisMonth => addedThisMonthLabel;
  String get topChapterLabel => isTr ? 'En Çok İş Yapılan' : 'Top Chapter';
  String get topChapter => topChapterLabel;

  // Experience Kayıtlarım (Records) & Çıktı (Export)
  String get searchExperienceHint => isTr
      ? 'Açıklama, referans veya not ara'
      : 'Search description, reference or note';
  String get searchPlaceholder => searchExperienceHint;
  String get exportTheseResultsBtn =>
      isTr ? 'Bu sonuçları dışa aktar' : 'Export these results';
  String get exportTheseResults => exportTheseResultsBtn;
  String get excelSectionTitle => 'Excel';
  String get excelExportTitle => excelSectionTitle;
  String get photosZipSectionTitle =>
      isTr ? 'Görseller (ZIP)' : 'Photos (ZIP)';
  String get photosZipTitle => photosZipSectionTitle;
  String get gallerySectionTitle => isTr ? 'Galeri' : 'Gallery';
  String get galleryTitle => gallerySectionTitle;
  String get backupShortcutTitle => isTr ? 'Yedek' : 'Backup';
  String get goToItemBtn => isTr ? 'Item\'a git' : 'Go to item';
  String get goToItem => goToItemBtn;

  // Settings & Logbook->Experience Sync
  String get logbookToExperienceToggle => isTr
      ? 'Logbook kayıtlarını Experience\'a da ekle'
      : 'Also add Logbook records to Experience';
  String get logbookToExpTitle => logbookToExperienceToggle;
  String get logbookToExpSubtitle => isTr
      ? 'Logbook\'a eklenen/düzenlenen işler otomatik olarak Experience listesine de yansır.'
      : 'Tasks added or edited in Logbook are automatically synced to Experience.';
  String askSyncExistingRecords(int count) => isTr
      ? 'Mevcut $count Logbook kaydını da Experience\'a ekleyeyim mi?'
      : 'Would you like to add your existing $count Logbook records to Experience as well?';
  String syncExistingPrompt(int count) => askSyncExistingRecords(count);
  String get yesAddAllBtn => isTr ? 'Evet, ekle' : 'Yes, add them';
  String get yesAddExisting => yesAddAllBtn;
  String get noOnlyFutureBtn =>
      isTr ? 'Sadece bundan sonrakileri ekle' : 'Only future records';
  String get onlyFutureRecords => noOnlyFutureBtn;

  String get languageLabel => isTr ? 'Dil' : 'Language';
  String get languageSystem => isTr ? 'Sistem' : 'System';
  String get languageTr => 'Türkçe';
  String get languageTurkish => languageTr;
  String get languageEn => 'English';
  String get languageEnglish => languageEn;
  String get licenseCategoryLabel =>
      isTr ? 'Lisans kategorisi' : 'Licence category';
  String get licenceCategoryLabel => licenseCategoryLabel;

  // Ask Name on First Export
  String get askNameBeforeExportTitle => isTr
      ? 'Defterde adın yazsın mı?'
      : 'Would you like your name on the logbook?';
  String get askNameForExportTitle => askNameBeforeExportTitle;
  String get askNameBeforeExportBody => isTr
      ? 'Excel çıktısında kapak sayfasına ve imza sütununa adının otomatik yazılması için adını girebilirsin.'
      : 'Enter your full name to automatically fill the cover sheet and signature column in the Excel export.';
  String get askNameForExportBody => askNameBeforeExportBody;
  String get skipForNowBtn => isTr ? 'Şimdi değil' : 'Not now';

  /// Formats duration according to Section 2.2:
  /// "Ondalık: süre alanında Türkçede 1,5 saat, İngilizcede 1.5 h; veritabanında sayı olarak saklanır."
  String formatDuration(double hours) {
    final text = hours % 1 == 0
        ? hours.toInt().toString()
        : hours.toStringAsFixed(1);
    final formatted = isTr ? text.replaceAll('.', ',') : text;
    return isTr ? '$formatted saat' : '$formatted h';
  }

  static double? parseDuration(String input) {
    final normalized = input.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  // ===========================================================================
  // FOLLOW-UP (ARIZA DEFTERİ) STRINGS
  // ===========================================================================

  String get moduleFollowUpTitle => 'Follow-Up';
  String get moduleFollowUpDesc =>
      isTr ? 'Arızalar, çözümleri ve notların' : 'Your faults and solutions';

  String followUpStatusLine(int totalCount, int trackedCount, int dueCount) {
    if (totalCount == 0) {
      return isTr ? 'Henüz not yok' : 'No notes yet';
    }
    final base = isTr
        ? '$totalCount not · $trackedCount takipte'
        : '$totalCount notes · $trackedCount tracked';
    if (dueCount > 0) {
      return isTr ? '$base · $dueCount takibi geldi' : '$base · $dueCount due';
    }
    return base;
  }

  String get followUpQuickAddBtn => isTr ? '+ Not' : '+ Note';
  String get followUpQuickNoteBtn => isTr ? 'Hızlı Not' : 'Quick Note';
  String get followUpTabNotes => isTr ? 'Notlar' : 'Notes';
  String get followUpTabSections => isTr ? 'Bölümler' : 'Sections';
  String get followUpTabTracking => isTr ? 'Arızalar' : 'Faults';
  String get followUpTabSearch => isTr ? 'Ara' : 'Search';
  String get followUpFabAddNote => isTr ? '+ Not' : '+ Note';
  String get followUpFabAddFault => isTr ? '+ Arıza' : '+ Fault';

  String get followUpEmptyNotesTitle => isTr
      ? 'Henüz not yok — ilk arıza notunu ekle'
      : 'No notes yet — add your first fault note';
  String get followUpEmptyNotesBody => isTr
      ? 'Vardiya arasında gördüğün bir arızayı, parça numarasını veya çözümü 30 saniyede kaydet.'
      : 'Record a fault, part number, or solution in 30 seconds between shifts.';
  String get followUpAddFirstNoteBtn =>
      isTr ? 'İlk Notu Ekle' : 'Add First Note';

  String get followUpQuickNoteMode => isTr ? 'Hızlı Not' : 'Quick Note';
  String get followUpDetailedNoteMode => isTr ? 'Detaylı Not' : 'Detailed Note';
  String get followUpAddDetailBtn => isTr ? 'Detay ekle' : 'Add details';
  String get followUpSwitchToQuickBtn =>
      isTr ? 'Hızlı görünüme dön' : 'Back to quick mode';

  String get followUpTitleLabel => isTr ? 'Başlık *' : 'Title *';
  String get followUpTitleHint => isTr
      ? 'Örn: Pack 1 kalkıştan sonra fault'
      : 'e.g. Pack 1 fault after takeoff';
  String get followUpTitleRequiredError =>
      isTr ? 'Başlık zorunludur' : 'Title is required';
  String get followUpTypeLabel => isTr ? 'Tür' : 'Type';
  String get followUpStatusLabel => isTr ? 'Durum' : 'Status';
  String get followUpDateLabel => isTr ? 'Tarih' : 'Date';
  String get followUpAtaLabel => isTr ? 'ATA Chapter' : 'ATA Chapter';
  String get followUpAtaSubHint =>
      isTr ? 'İsteğe bağlı alt bölüm (ör. 21-51)' : 'Optional sub-section (e.g. 21-51)';
  String get followUpAcTypeLabel => isTr ? 'Uçak Tipi' : 'Aircraft Type';
  String get followUpRegLabel => isTr ? 'Tescil' : 'Registration';
  String get followUpStationLabel => isTr ? 'İstasyon' : 'Station';
  String get followUpFaultMsgLabel =>
      isTr ? 'Arıza Mesajı / Kodu' : 'Fault Message / Code';
  String get followUpFaultMsgHint => isTr
      ? 'Örn: AIR PACK 1 FAULT (ECAM, EICAS, CMC, BITE)'
      : 'e.g. AIR PACK 1 FAULT (ECAM, EICAS, CMC, BITE)';
  String get followUpQuickNoteBoxLabel => isTr ? 'Not' : 'Note';
  String get followUpQuickNoteBoxHint => isTr
      ? 'Kısa belirti, gözlem veya yapılan iş...'
      : 'Brief symptom, observation or action taken...';
  String get followUpSymptomLabel => isTr ? 'Belirti' : 'Symptom';
  String get followUpCauseLabel => isTr ? 'Neden' : 'Cause';
  String get followUpSolutionLabel =>
      isTr ? 'Çözüm / Yapılan İş' : 'Solution / Action Taken';
  String get followUpReferencesLabel => isTr ? 'Referanslar' : 'References';
  String get followUpPartsLabel =>
      isTr ? 'Parça Numaraları' : 'Part Numbers';
  String get followUpTagsLabel => isTr ? 'Etiketler' : 'Tags';
  String get followUpPhotosLabel =>
      isTr ? 'Fotoğraflar (En fazla 5)' : 'Photos (Max 5)';
  String get followUpDateReminderLabel =>
      isTr ? 'Takip Tarihi (Hatırlatıcı)' : 'Follow-Up Date (Reminder)';
  String get followUpLinksLabel => isTr ? 'Bağlantılar' : 'Linked Records';
  String get followUpPinnedLabel =>
      isTr ? 'Listenin en üstüne sabitle' : 'Pin to top of list';

  String followUpSimilarNotesWarning(int count) => isTr
      ? 'Benzer $count not var'
      : '$count similar note(s) found';
  String get followUpDraftRestoredMsg => isTr
      ? 'Kaydedilmemiş not taslağı geri yüklendi.'
      : 'Unsaved note draft restored.';
  String get followUpClearDraftBtn =>
      isTr ? 'Taslağı Temizle' : 'Clear Draft';

  String get followUpClearAllFilters =>
      isTr ? 'Tümünü temizle' : 'Clear all';
  String get followUpSaveFilterBtn =>
      isTr ? 'Filtreyi kaydet' : 'Save filter';
  String get followUpSavedFiltersLabel =>
      isTr ? 'Kayıtlı Filtreler' : 'Saved Filters';
  String get followUpGroupByLabel => isTr ? 'Gruplama' : 'Group by';
  String get followUpSortByLabel => isTr ? 'Sıralama' : 'Sort by';
  String get followUpExportListBtn =>
      isTr ? 'Listeyi Dışa Aktar' : 'Export List';
  String get followUpHideRegistrationsLabel =>
      isTr ? 'Tescilleri gizle' : 'Hide registrations';

  String get followUpSearchHint => isTr
      ? 'Arıza mesajı, P/N, AMM kodu veya kelime ara...'
      : 'Search fault message, P/N, AMM code or keyword...';
  String get followUpRecentSearchesTitle =>
      isTr ? 'Son Aramalar' : 'Recent Searches';
  String get followUpSuggestionsTitle => isTr ? 'Öneriler' : 'Suggestions';
  String followUpDidYouMean(String suggestion) => isTr
      ? 'Bunu mu demek istedin: "$suggestion"?'
      : 'Did you mean: "$suggestion"?';

  String get followUpTimelineTitle =>
      isTr ? 'Zaman Çizelgesi' : 'Timeline';
  String get followUpAddUpdateBtn =>
      isTr ? '+ Güncelleme Ekle' : '+ Add Update';
  String get followUpSnooze3DaysBtn =>
      isTr ? '3 gün ertele' : 'Snooze 3 days';
  String get followUpMarkResolvedBtn =>
      isTr ? 'Çözüldü işaretle' : 'Mark resolved';
  String get followUpCreateFromRecordBtn =>
      isTr ? 'Follow-Up notu oluştur' : 'Create Follow-Up note';
  String get followUpShareTextBtn =>
      isTr ? 'Metin Olarak Paylaş' : 'Share as Text';
  String get followUpExportPdfBtn =>
      isTr ? 'PDF Olarak İndir' : 'Export as PDF';
  String get followUpExportExcelBtn =>
      isTr ? 'Excel Olarak İndir' : 'Export as Excel';

  // ===========================================================================
  // FIREBASE AI SCAN STRINGS
  // ===========================================================================

  String get fastScanTitle => isTr ? 'Hızlı tara' : 'Fast scan';
  String get fastScanSubtitle => isTr
      ? 'Cihazda, çevrimdışı, ücretsiz (ML Kit)'
      : 'On-device, offline, free (ML Kit)';
  String get aiScanTitle => isTr ? 'AI ile tara' : 'Scan with AI';
  String get aiScanSubtitle =>
      isTr ? 'Görsel okunmak üzere gönderilir.' : 'Image is sent to be read.';
  String aiScanRemainingBadge(int remaining, int limit) => isTr
      ? 'Kalan hak: $remaining / $limit'
      : 'Remaining today: $remaining / $limit';
  String get tryAgainWithAiBtn =>
      isTr ? 'AI ile tekrar dene' : 'Try again with AI';
  bool get _isTr => cancelBtn != 'Cancel';

  // AI Scan strings
  String get aiConsentTitle => _isTr
      ? 'AI ile Tarama ve Veri Paylaşımı'
      : 'AI Scanning & Data Sharing';
  String get aiConsentBody => _isTr
      ? 'Seçtiğiniz belge görseli, bakım alanlarının okunması amacıyla güvenli bağlantı üzerinden bulut AI servisine gönderilir. Yalnızca kendi işvereninizin kurallarına uygun belgeleri tarayın; kişi adları kaydedilmez.'
      : 'The selected document image is sent over a secure connection to the cloud AI service to extract maintenance fields. Only scan documents permitted by your employer; personal names are not stored.';
  String get aiConsentCancelBtn => _isTr ? 'Vazgeç' : 'Cancel';
  String get aiConsentAcceptBtn =>
      _isTr ? 'Anladım, Gönder' : 'I Understand, Send';
  String get aiCropDialogTitle =>
      _isTr ? 'Taranacak Bölgeyi Çerçevele' : 'Frame Region to Scan';
  String get aiCropUseFullBtn => _isTr ? 'Tam Sayfa' : 'Full Page';
  String get aiCropDialogHint => _isTr
      ? 'ATL sayfasında yalnızca ilgili maddeyi çerçeveleyebilir veya tam sayfayı gönderebilirsiniz.'
      : 'You can frame only the relevant item block on an ATL page or send the full page.';
  String get aiCropConfirmBtn =>
      _isTr ? 'AI ile Tara' : 'Scan with AI';
  String aiQuotaRemaining(int remaining, int limit) => _isTr
      ? 'Bugün kalan AI tarama hakkı: $remaining / $limit'
      : 'Remaining AI scans today: $remaining / $limit';
  String get aiScanPrivacyNotice => _isTr
      ? 'Görsel okunmak üzere gönderilir.'
      : 'Image is sent for text recognition.';
  String get aiDailyLimitReached => _isTr
      ? 'Günlük AI tarama hakkın doldu. Hızlı tarama ile devam edebilirsin.'
      : 'Your daily AI scan limit is reached. You can continue with Fast scan.';
  String get aiScanningProgress => _isTr
      ? 'Belge AI ile okunuyor (en fazla 30 sn)...'
      : 'Reading document with AI (up to 30s)...';
  String get aiErrorUnavailable => _isTr
      ? 'AI servisine şu anda ulaşılamıyor. Hızlı tarama ile veya elle devam edebilirsin.'
      : 'AI service is currently unavailable. You can continue with Fast scan or manually.';
  String get aiRetrySuggestion =>
      _isTr ? 'AI ile tekrar dene' : 'Retry with AI';
  String get aiRetrySuggestionHint => _isTr
      ? 'El yazılı ATL veya düşük okunurluklu belgelerde AI ile tarama daha yüksek doğruluk sağlar.'
      : 'Scanning with AI provides higher accuracy on handwritten ATL pages or low-clarity documents.';
  String get aiConsentSettingTitle =>
      _isTr ? 'AI ile Tarama Veri Gönderim İzni' : 'AI Scan Data Sharing Consent';
  String get aiConsentSettingSubtitle => _isTr
      ? 'Görsellerin okunmak üzere AI servisine gönderilmesine izin ver'
      : 'Allow sending images to the AI service for recognition';
  String get aiLocalTestOverrideTitle => _isTr
      ? 'AI Tarama Yerel Test Modu'
      : 'AI Scan Local Test Override';
  String get aiLocalTestOverrideSubtitle => _isTr
      ? 'Remote Config kapalıyken cihazda AI ile Tara seçeneğini göster'
      : 'Show Scan with AI option on device when Remote Config is disabled';

  // Follow-Up strings
  String get tabFollowUpNotes => _isTr ? 'Notlar' : 'Notes';
  String get tabFollowUpFaults => _isTr ? 'Arızalar' : 'Faults';
  String get tabFollowUpTrack => tabFollowUpFaults;
  String get tabFollowUpSections => _isTr ? 'Bölümler' : 'Sections';
  String get tabFollowUpSearch => _isTr ? 'Ara' : 'Search';
  String get followUpQuickNotesEmpty => _isTr
      ? 'Henüz hızlı not eklenmedi. "+ Not" butonu ile ilk hızlı notunuzu ekleyebilirsiniz.'
      : 'No quick notes yet. Tap "+ Note" to add your first quick note.';
  String get followUpFaultsEmpty => _isTr
      ? 'Henüz arıza kaydı bulunmuyor. "+ Arıza" butonu ile yeni arıza kaydı oluşturabilirsiniz.'
      : 'No fault records yet. Tap "+ Fault" to create a new fault record.';

  String get followUpQuickNoteTitle => _isTr ? 'Hızlı Not' : 'Quick Note';
  String get followUpDetailedNoteTitle =>
      _isTr ? 'Detaylı Arıza Notu' : 'Detailed Fault Note';
  String get followUpPinLabel => _isTr ? 'Üste sabitle' : 'Pin to top';
  String get followUpTitleRequiredMsg =>
      _isTr ? 'Başlık alanı zorunludur.' : 'Title is required.';
  String get followUpAircraftTypeLabel =>
      _isTr ? 'Uçak Tipi' : 'Aircraft Type';
  String get followUpRegistrationLabel =>
      _isTr ? 'Tescil' : 'Registration';
  String get followUpNoteBoxLabel => _isTr ? 'Not' : 'Note';
  String get followUpNoteBoxHint => _isTr
      ? 'Gözleminizi, yaptığınız işlemi veya ipucunu kısaca yazın...'
      : 'Briefly write your observation, action taken, or tip...';
  String get followUpAddDetailsBtn => _isTr ? 'Detay ekle' : 'Add details';

  String get followUpTypeFault => _isTr ? 'Arıza' : 'Fault';
  String get followUpTypeTip => _isTr ? 'İpucu' : 'Tip';
  String get followUpTypeProcedure => _isTr ? 'Prosedür' : 'Procedure';
  String get followUpTypeInfo => _isTr ? 'Bilgi' : 'Info';

  String get followUpStatusOpen => _isTr ? 'Açık' : 'Open';
  String get followUpStatusWatching => _isTr ? 'İzleniyor' : 'Watching';
  String get followUpStatusResolved => _isTr ? 'Çözüldü' : 'Resolved';

  String get followUpAddRefBtn => _isTr ? '+ Referans' : '+ Reference';
  String get followUpAddPartBtn => _isTr ? '+ Parça' : '+ Part';
  String get followUpPartRemoved => _isTr ? 'Sökülen' : 'Removed';
  String get followUpPartInstalled => _isTr ? 'Takılan' : 'Installed';

  String get followUpTimelineHint => _isTr
      ? 'Örn: 3 uçuş sonra tekrar kontrol edildi, arıza yok.'
      : 'E.g.: Checked after 3 flights, no fault recurred.';
  String get followUpExportBtn =>
      _isTr ? 'Paylaş / Dışa Aktar' : 'Share / Export';
  String get followUpHideRegistrations =>
      _isTr ? 'Tescilleri gizle' : 'Hide registrations';
  String get followUpHideRegistrationsSub => _isTr
      ? 'Uçak tescil bilgisini ve metin içindeki kuyruk kodlarını çıktılardan kaldırır'
      : 'Removes aircraft registration fields and tail numbers from exported outputs';
  String get followUpExportSinglePdfBtn =>
      _isTr ? 'PDF Olarak Paylaş' : 'Share as PDF';
  String get followUpExportListPdfBtn => _isTr ? 'PDF' : 'PDF';
  String get followUpExportListExcelBtn => _isTr ? 'Excel' : 'Excel';

  String get followUpDeleteConfirmTitle =>
      _isTr ? 'Not Silinsin mi?' : 'Delete Note?';
  String get followUpDeleteConfirmBody => _isTr
      ? 'Bu Follow-Up notu silinecek. 5 saniye içinde geri alabilirsiniz.'
      : 'This Follow-Up note will be deleted. You can undo within 5 seconds.';
  String get followUpDeletedSnack =>
      _isTr ? 'Follow-Up notu silindi.' : 'Follow-Up note deleted.';

  String get followUpSaveFilterDialogHint =>
      _isTr ? 'Örn: A330 Bleed Arızaları' : 'E.g.: A330 Bleed Faults';
  String get followUpPresetOpenFaults =>
      _isTr ? 'Açık arızalar' : 'Open faults';
  String get followUpPresetDue =>
      _isTr ? 'Takibi gelenler' : 'Due follow-ups';
  String get followUpPresetMissingSolution =>
      _isTr ? 'Çözümü eksik' : 'Missing solution';

  String get followUpSortUpdated =>
      _isTr ? 'Son güncellenen' : 'Recently updated';
  String get followUpSortCreated =>
      _isTr ? 'Oluşturma tarihi' : 'Created date';
  String get followUpSortFollowUp =>
      _isTr ? 'Takip tarihi' : 'Follow-up date';
  String get followUpSortAta => _isTr ? 'ATA sırası' : 'ATA order';

  String get followUpEmptyState => _isTr
      ? 'Henüz Follow-Up notu bulunmuyor. "+ Not" ile ilk arıza veya çözüm notunuzu ekleyebilirsiniz.'
      : 'No Follow-Up notes yet. Tap "+ Note" to add your first fault or solution note.';

  String get followUpGroupAta => _isTr ? 'ATA' : 'ATA';
  String get followUpGroupAircraft => _isTr ? 'Uçak Tipi' : 'Aircraft';
  String get followUpGroupRegistration => _isTr ? 'Tescil' : 'Reg';
  String get followUpGroupTag => _isTr ? 'Etiket' : 'Tag';
  String get followUpGroupMonth => _isTr ? 'Ay' : 'Month';

  String get followUpNoTrackedNotes => _isTr
      ? 'Şu anda açık veya izlenen arıza notu bulunmuyor.'
      : 'No open or watched fault notes right now.';
  String get followUpOverdueBadge =>
      _isTr ? 'Takip zamanı geldi' : 'Follow-up due';
  String get followUpActionMarkResolved =>
      _isTr ? 'Çözüldü işaretle' : 'Mark resolved';
  String get followUpActionSnooze3Days =>
      _isTr ? '3 gün ertele' : 'Snooze 3 days';
  String get followUpActionOpenNote => _isTr ? 'Notu aç' : 'Open note';
  String get followUpRecentSearches =>
      _isTr ? 'Son Aramalar' : 'Recent Searches';
}
