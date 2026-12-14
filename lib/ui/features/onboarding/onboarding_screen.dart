import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';

class OnboardingScreen extends StatefulWidget {
  final AppViewModel viewModel;

  const OnboardingScreen({super.key, required this.viewModel});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // 0: Welcome, 1: Licence Category Selection, 2: Bulk Permissions (Rapor 3 Böl. 3.2)
  int _step = 0;
  String _selectedCategory = 'B1';
  bool _aiScanConsent = false;
  bool _mediaPermission = true;
  bool _notificationPermission = true;
  bool _isSaving = false;

  void _onCategoryTapped(String category) {
    if (_isSaving) return;
    setState(() {
      _selectedCategory = category;
      _step = 2;
    });
  }

  Future<void> _confirmPermissionsAndFinish() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await widget.viewModel.saveBulkOnboardingPermissions(
      aiConsent: _aiScanConsent,
      mediaConsent: _mediaPermission,
      notificationConsent: _notificationPermission,
    );
    await widget.viewModel.selectCategoryAndCompleteOnboarding(
      _selectedCategory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.viewModel.strings;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: switch (_step) {
            0 => _buildWelcomeStep(theme, s),
            1 => _buildCategoryStep(theme, s),
            _ => _buildBulkPermissionsStep(theme, s),
          },
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(ThemeData theme, AppStrings s) {
    final vm = widget.viewModel;
    final currentLang = vm.effectiveLocale.languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: SegmentedButton<String>(
            key: const Key('onboarding_lang_toggle'),
            segments: const [
              ButtonSegment<String>(
                value: 'tr',
                label: Text('TR'),
              ),
              ButtonSegment<String>(
                value: 'en',
                label: Text('EN'),
              ),
            ],
            selected: {currentLang == 'en' ? 'en' : 'tr'},
            onSelectionChanged: (sel) {
              final chosen = sel.first;
              vm.setLanguagePreference(
                chosen == 'en'
                    ? AppLanguagePreference.en
                    : AppLanguagePreference.tr,
              );
            },
          ),
        ),
        const Spacer(),
        const Center(
          child: StampLogoWidget(
            key: Key('onboarding_stamp_logo'),
            height: 76,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          s.welcomeTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          s.welcomeSubtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            height: 1.38,
          ),
        ),
        const Spacer(),
        ElevatedButton.icon(
          key: const Key('onboarding_start_btn'),
          onPressed: () => setState(() => _step = 1),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(s.continueText),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            s.websiteUrl,
            key: const Key('onboarding_website_link'),
            style: const TextStyle(
              color: AppTheme.primaryBlue,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.copyrightLine,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryStep(ThemeData theme, AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _isSaving ? null : () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                s.selectCategoryTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _buildCategoryCard(
          key: const Key('select_b1_card'),
          theme: theme,
          code: 'B1',
          subtitle: s.b1Subtitle,
          color: AppTheme.primaryBlue,
          onTap: () => _onCategoryTapped('B1'),
        ),
        const SizedBox(height: 18),
        _buildCategoryCard(
          key: const Key('select_b2_card'),
          theme: theme,
          code: 'B2',
          subtitle: s.b2Subtitle,
          color: const Color(0xFF0369A1),
          onTap: () => _onCategoryTapped('B2'),
        ),
        const Spacer(),
        if (_isSaving)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          ),
        Text(
          s.copyrightLine,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
        ),
      ],
    );
  }

  /// Rapor 3 Bölüm 3.2.1 & 5: Uygulama ilk açılışında tek bir toplu izin ekranı
  /// (AI ile belge tarama, kamera/galeri medya erişimi ve takip bildirimleri).
  Widget _buildBulkPermissionsStep(ThemeData theme, AppStrings s) {
    final isTr = s.isTr;
    return Column(
      key: const Key('onboarding_bulk_permissions_step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _isSaving ? null : () => setState(() => _step = 1),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                isTr ? 'Uygulama İzinleri' : 'App Permissions',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          isTr
              ? 'Hangarda hızlı belge tarama, kanıt fotoğrafı ekleme ve arıza takip hatırlatmaları için aşağıdaki izinleri tek adımda onaylayabilirsiniz.'
              : 'Approve the permissions below in one step for fast document scanning, evidence photos, and follow-up reminders.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        Expanded(
          child: SingleChildScrollView(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('onboarding_perm_ai_switch'),
                      secondary: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                      title: Text(
                        isTr
                            ? 'AI ile Belge Tarama İzni'
                            : 'AI Document Scanning Consent',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        isTr
                            ? 'Seçtiğiniz task card ve ATL görsellerinin okunmak üzere AI servisine gönderilmesine izin ver'
                            : 'Allow sending selected task card and ATL images to the AI service for recognition',
                      ),
                      value: _aiScanConsent,
                      onChanged: (v) => setState(() => _aiScanConsent = v),
                    ),
                    const Divider(),
                    SwitchListTile(
                      key: const Key('onboarding_perm_media_switch'),
                      secondary: const Icon(
                        Icons.camera_alt_outlined,
                        color: AppTheme.activeGreen,
                      ),
                      title: Text(
                        isTr
                            ? 'Kamera ve Galeri Erişimi'
                            : 'Camera & Gallery Access',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        isTr
                            ? 'Belge tarama ve iş kayıtlarına fotoğraf ekleme için medya erişimi'
                            : 'Media access for scanning documents and attaching photos',
                      ),
                      value: _mediaPermission,
                      onChanged: (v) => setState(() => _mediaPermission = v),
                    ),
                    const Divider(),
                    SwitchListTile(
                      key: const Key('onboarding_perm_notif_switch'),
                      secondary: const Icon(
                        Icons.notifications_active_outlined,
                        color: AppTheme.followUpAmber,
                      ),
                      title: Text(
                        isTr
                            ? 'Arıza Takip Bildirimleri'
                            : 'Follow-Up Notifications',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        isTr
                            ? 'Follow-Up takip tarihi gelen arızalar için yerel hatırlatma bildirimleri'
                            : 'Local reminder notifications for due Follow-Up fault notes',
                      ),
                      value: _notificationPermission,
                      onChanged: (v) =>
                          setState(() => _notificationPermission = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          key: const Key('onboarding_permissions_confirm_btn'),
          onPressed: _isSaving ? null : _confirmPermissionsAndFinish,
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: Text(
            isTr ? 'İzinleri Onayla ve Başla' : 'Confirm Permissions & Start',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          s.copyrightLine,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
        ),
      ],
    );
  }

  Widget _buildCategoryCard({
    required Key key,
    required ThemeData theme,
    required String code,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(16),
      onTap: _isSaving ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.65),
            width: 2,
          ),
          color: theme.cardTheme.color,
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                code,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: color,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
