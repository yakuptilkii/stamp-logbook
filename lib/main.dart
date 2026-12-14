import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'data/repositories/logbook_repository.dart';
import 'data/services/backup_service.dart';
import 'data/services/catalog_loader_service.dart';
import 'data/services/database_service.dart';
import 'data/services/excel_export_service.dart';
import 'data/services/photo_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/experience/experience_shell.dart';
import 'ui/features/followup/followup_shell.dart';
import 'ui/features/home/home_shell.dart';
import 'ui/features/home/main_hub_screen.dart';
import 'ui/features/onboarding/onboarding_screen.dart';
import 'ui/view_models/app_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  DatabaseService.ensureFfiInitialized();

  final dbService = DatabaseService();
  final photoService = PhotoService();
  final catalogLoader = CatalogLoaderService(dbService);
  final excelService = ExcelExportService();
  final backupService = BackupService(dbService, photoService);
  final repository = LogbookRepository(dbService);

  final viewModel = AppViewModel(
    repository: repository,
    catalogLoader: catalogLoader,
    excelService: excelService,
    photoService: photoService,
    backupService: backupService,
  );

  unawaited(viewModel.initialize());

  runApp(LogbookApp(viewModel: viewModel));
}

class LogbookApp extends StatelessWidget {
  final AppViewModel viewModel;

  const LogbookApp({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'STAMP',
          debugShowCheckedModeBanner: false,
          locale: viewModel.effectiveLocale,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: viewModel.themeMode,
          home: viewModel.isInitializing
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : viewModel.needsOnboarding
                  ? OnboardingScreen(viewModel: viewModel)
                  : switch (viewModel.activeModule) {
                      ActiveModule.home => MainHubScreen(viewModel: viewModel),
                      ActiveModule.logbook => HomeShell(viewModel: viewModel),
                      ActiveModule.experience =>
                        ExperienceShell(viewModel: viewModel),
                      ActiveModule.followUp =>
                        FollowUpShell(viewModel: viewModel),
                    },
        );
      },
    );
  }
}
