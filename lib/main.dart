import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import 'controllers/library_controller.dart';
import 'views/library_page.dart';
import 'views/folder_contents_screen.dart';
import 'models/library_item.dart';
import 'services/conversion_notifications.dart';

const _appCheckDebugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: _appCheckDebugToken.isNotEmpty
          ? AndroidDebugProvider(debugToken: _appCheckDebugToken)
          : kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
    );
  } catch (error) {
    if (kDebugMode) debugPrint('Firebase initialization failed (${error.runtimeType}).');
  }
  runApp(const PdfStudioApp());
}

class PdfStudioApp extends StatefulWidget {
  const PdfStudioApp({super.key});
  @override
  State<PdfStudioApp> createState() => _PdfStudioAppState();
}

class _PdfStudioAppState extends State<PdfStudioApp> {
  late final LibraryController controller;
  final _navigatorKey = GlobalKey<NavigatorState>();
  ThemeMode _themeMode = ThemeMode.system;
  String _language = 'Auto';
  @override
  void initState() {
    super.initState();
    controller = LibraryController();
    ConversionNotifications.onOpenPath = _openConvertedFolder;
    unawaited(_loadInitialState());
  }

  Future<void> _loadInitialState() async {
    await controller.load();
    await _loadSettings();
    await ConversionNotifications.initializeAndHandleLaunch();
  }

  Future<void> _openConvertedFolder(String path) async {
    await WidgetsBinding.instance.endOfFrame;
    final directory = File(path).parent.path;
    LibraryItem? folder;
    for (final item in controller.items) {
      if (item.kind == 'folder' && item.path == directory) { folder = item; break; }
    }
    folder ??= LibraryItem(id: 'library-root-notification', name: 'Files', path: directory, kind: 'folder', addedAt: DateTime.now());
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    await navigator.push(MaterialPageRoute<void>(builder: (_) => FolderContentsScreen(folder: folder!, controller: controller)));
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _language = prefs.getString('settings.language') ?? 'Auto';
      _themeMode = switch (prefs.getString('settings.theme') ?? 'system') {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    });
  }

  Future<void> _setLanguage(String language) async {
    setState(() => _language = language);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('settings.language', language);
  }

  Future<void> _setTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString('settings.theme', value);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Locale? get _locale => switch (_language) {
    'Nederlands' => const Locale('nl'),
    'English' => const Locale('en'),
    'Français' => const Locale('fr'),
    'Deutsch' => const Locale('de'),
    'Italiano' => const Locale('it'),
    '日本語' => const Locale('ja'),
    '한국어' => const Locale('ko'),
    'Português' => const Locale('pt'),
    'Русский' => const Locale('ru'),
    'Español' => const Locale('es'),
    '中文' => const Locale('zh'),
    _ => null,
  };
  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigatorKey,
    title: 'Paper — File manager',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2F80ED),
        brightness: Brightness.light,
      ),
      fontFamily: 'Roboto',
      iconTheme: const IconThemeData(color: Color(0xFF505866)),
      cardTheme: CardThemeData(
        color: const Color(0xFFFFFFFF),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF7F8FA),
        foregroundColor: Color(0xFF202124),
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFFFFFFFF),
        indicatorColor: const Color(0xFFE6F0FF),
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFFFFFF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE5E7EB),
        thickness: 1,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: Color(0xFFFFFFFF)),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFFF9FAFC),
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF2F80ED),
        foregroundColor: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? const Color(0xFF2F80ED) : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? const Color(0xFF2F80ED) : null,
        ),
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: const Color(0xFF202124),
        displayColor: const Color(0xFF202124),
        fontFamily: 'Roboto',
      ),
      splashColor: const Color(0x142F80ED),
      highlightColor: const Color(0x0A2F80ED),
    ),
    darkTheme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF121318),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2F80ED),
        brightness: Brightness.dark,
      ),
      fontFamily: 'Roboto',
      iconTheme: const IconThemeData(color: Color(0xFFD5D9E2)),
      textTheme: ThemeData.dark().textTheme.apply(
        bodyColor: const Color(0xFFE6E8ED),
        displayColor: const Color(0xFFF4F5F7),
        fontFamily: 'Roboto',
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1D2028),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF121318),
        foregroundColor: Color(0xFFE6E8ED),
        elevation: 0,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFF191B22),
        indicatorColor: Color(0xFF253A59),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, color: Color(0xFFE1E5ED)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF20232B),
        hintStyle: const TextStyle(color: Color(0xFF9AA2B1)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF3B404B)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF3B404B)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF343842),
        thickness: 1,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF242730)),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF20232B),
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Color(0xFF262A33),
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF30343E),
        contentTextStyle: TextStyle(color: Color(0xFFF4F5F7)),
        behavior: SnackBarBehavior.floating,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF2F80ED),
        foregroundColor: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? const Color(0xFF63A1FF) : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? const Color(0xFF63A1FF) : null,
        ),
      ),
    ),
    themeMode: _themeMode,
    locale: _locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: LibraryPage(
      controller: controller,
      language: _language,
      themeMode: _themeMode,
      onLanguageChanged: _setLanguage,
      onThemeChanged: _setTheme,
    ),
  );
}
