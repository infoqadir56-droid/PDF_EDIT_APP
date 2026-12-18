import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('nl'),
    Locale('pt'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Paper PDF'**
  String get appTitle;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @recents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get recents;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @followUs.
  ///
  /// In en, this message translates to:
  /// **'Follow Us'**
  String get followUs;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// No description provided for @importFrom.
  ///
  /// In en, this message translates to:
  /// **'Import From'**
  String get importFrom;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photos;

  /// No description provided for @createNew.
  ///
  /// In en, this message translates to:
  /// **'Create New'**
  String get createNew;

  /// No description provided for @createEmptyPdf.
  ///
  /// In en, this message translates to:
  /// **'Create empty PDF'**
  String get createEmptyPdf;

  /// No description provided for @createNewFolder.
  ///
  /// In en, this message translates to:
  /// **'Create new folder'**
  String get createNewFolder;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @issue.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get issue;

  /// No description provided for @issueHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the issue in detail. You could add attachments with the button below after a tap.'**
  String get issueHint;

  /// No description provided for @diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Send diagnostic data to help resolve issues'**
  String get diagnostics;

  /// No description provided for @diagnosticsNote.
  ///
  /// In en, this message translates to:
  /// **'Only app version, device model, OS version and app language are included.'**
  String get diagnosticsNote;

  /// No description provided for @attachFiles.
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get attachFiles;

  /// No description provided for @addMore.
  ///
  /// In en, this message translates to:
  /// **'Add more'**
  String get addMore;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// No description provided for @noEditableText.
  ///
  /// In en, this message translates to:
  /// **'No editable text on this page'**
  String get noEditableText;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy Text'**
  String get copyText;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String selectedCount(Object count);

  /// No description provided for @saveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as'**
  String get saveAs;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from Favorites'**
  String get removeFromFavorites;

  /// No description provided for @yourLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get yourLibraryEmpty;

  /// No description provided for @tapPlusToAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a PDF or photo.'**
  String get tapPlusToAdd;

  /// No description provided for @noRecentFiles.
  ///
  /// In en, this message translates to:
  /// **'No recent files'**
  String get noRecentFiles;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get noFavorites;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sendSuccess.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your feedback is ready to send.'**
  String get sendSuccess;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @aiChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat with PDF'**
  String get aiChatTitle;

  /// No description provided for @aiNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiNewChat;

  /// No description provided for @aiAskHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about this PDF'**
  String get aiAskHint;

  /// No description provided for @aiSuggestionSummary.
  ///
  /// In en, this message translates to:
  /// **'Summarize this document'**
  String get aiSuggestionSummary;

  /// No description provided for @aiSuggestionPoints.
  ///
  /// In en, this message translates to:
  /// **'What are the key points?'**
  String get aiSuggestionPoints;

  /// No description provided for @aiSuggestionEntities.
  ///
  /// In en, this message translates to:
  /// **'List the dates, names and amounts'**
  String get aiSuggestionEntities;

  /// No description provided for @aiConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Document privacy'**
  String get aiConsentTitle;

  /// No description provided for @aiConsentBody.
  ///
  /// In en, this message translates to:
  /// **'To answer, parts of your document\'s text are sent to Google\'s Gemini service.'**
  String get aiConsentBody;

  /// No description provided for @aiAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get aiAgree;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiThinking;

  /// No description provided for @aiReading.
  ///
  /// In en, this message translates to:
  /// **'Reading document…'**
  String get aiReading;

  /// No description provided for @aiNoText.
  ///
  /// In en, this message translates to:
  /// **'No selectable text was found. This may be a scanned PDF.'**
  String get aiNoText;

  /// No description provided for @aiPassword.
  ///
  /// In en, this message translates to:
  /// **'This PDF is password protected. Unlock it, then try again.'**
  String get aiPassword;

  /// No description provided for @aiNetwork.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Check your connection and retry.'**
  String get aiNetwork;

  /// No description provided for @aiLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s limit of 30 AI requests.'**
  String get aiLimit;

  /// No description provided for @aiQuota.
  ///
  /// In en, this message translates to:
  /// **'The AI service is busy or its usage limit was reached. Please try again later.'**
  String get aiQuota;

  /// No description provided for @aiError.
  ///
  /// In en, this message translates to:
  /// **'The answer could not be generated. Please retry.'**
  String get aiError;

  /// No description provided for @aiRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get aiRetry;

  /// No description provided for @aiRunOcr.
  ///
  /// In en, this message translates to:
  /// **'Run OCR first'**
  String get aiRunOcr;

  /// No description provided for @aiCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiCopy;

  /// No description provided for @aiCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aiCopied;

  /// No description provided for @aiShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get aiShare;

  /// No description provided for @aiRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiRegenerate;

  /// No description provided for @aiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiStop;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask this document'**
  String get aiEmptyTitle;

  /// No description provided for @aiEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a suggestion or ask your own question about {fileName}.'**
  String aiEmptySubtitle(Object fileName);

  /// No description provided for @aiSummarizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Summarize PDF'**
  String get aiSummarizeTitle;

  /// No description provided for @aiSummaryScope.
  ///
  /// In en, this message translates to:
  /// **'Summary scope'**
  String get aiSummaryScope;

  /// No description provided for @aiWholeDocument.
  ///
  /// In en, this message translates to:
  /// **'Whole document'**
  String get aiWholeDocument;

  /// No description provided for @aiCurrentPage.
  ///
  /// In en, this message translates to:
  /// **'Current page'**
  String get aiCurrentPage;

  /// No description provided for @aiSummaryStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get aiSummaryStyle;

  /// No description provided for @aiShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get aiShort;

  /// No description provided for @aiDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get aiDetailed;

  /// No description provided for @aiBullets.
  ///
  /// In en, this message translates to:
  /// **'Bullet points'**
  String get aiBullets;

  /// No description provided for @aiGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate summary'**
  String get aiGenerate;

  /// No description provided for @aiSaveText.
  ///
  /// In en, this message translates to:
  /// **'Save as text file'**
  String get aiSaveText;

  /// No description provided for @aiSavedText.
  ///
  /// In en, this message translates to:
  /// **'Summary saved to {path}'**
  String aiSavedText(Object path);

  /// No description provided for @aiExplain.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get aiExplain;

  /// No description provided for @aiExplainTitle.
  ///
  /// In en, this message translates to:
  /// **'Explain selected text'**
  String get aiExplainTitle;

  /// No description provided for @aiTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get aiTranslate;

  /// No description provided for @aiTranslateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get aiTranslateTo;

  /// No description provided for @aiLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get aiLanguageEnglish;

  /// No description provided for @aiLanguageUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get aiLanguageUrdu;

  /// No description provided for @aiLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get aiLanguageArabic;

  /// No description provided for @aiLanguageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get aiLanguageSpanish;

  /// No description provided for @aiLanguageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get aiLanguageFrench;

  /// No description provided for @aiLanguageGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get aiLanguageGerman;

  /// No description provided for @aiLanguageHindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get aiLanguageHindi;

  /// No description provided for @aiChatEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask questions or create a summary from this PDF.'**
  String get aiChatEntrySubtitle;

  /// No description provided for @aiSummarizeEntry.
  ///
  /// In en, this message translates to:
  /// **'Summarize'**
  String get aiSummarizeEntry;

  /// No description provided for @toolPdfToPng.
  ///
  /// In en, this message translates to:
  /// **'PDF to PNG'**
  String get toolPdfToPng;

  /// No description provided for @toolExtractPages.
  ///
  /// In en, this message translates to:
  /// **'Extract Pages'**
  String get toolExtractPages;

  /// No description provided for @toolPowerPointToPdf.
  ///
  /// In en, this message translates to:
  /// **'PowerPoint to PDF'**
  String get toolPowerPointToPdf;

  /// No description provided for @toolsConvertToPdf.
  ///
  /// In en, this message translates to:
  /// **'Convert to PDF'**
  String get toolsConvertToPdf;

  /// No description provided for @toolReduceFileSize.
  ///
  /// In en, this message translates to:
  /// **'Reduce File Size'**
  String get toolReduceFileSize;

  /// No description provided for @toolRtfToPdf.
  ///
  /// In en, this message translates to:
  /// **'RTF to PDF'**
  String get toolRtfToPdf;

  /// No description provided for @toolCropPages.
  ///
  /// In en, this message translates to:
  /// **'Crop Pages'**
  String get toolCropPages;

  String get cropPage;
  String get cropRestore;
  String get cropApplyAll;
  String get cropDone;
  String get cropFailure;

  String get extractAll;
  String extractSelectedCount(int count);
  String get extractAction;
  String get extractFailure;

  /// No description provided for @toolWordToPdf.
  ///
  /// In en, this message translates to:
  /// **'Word to PDF'**
  String get toolWordToPdf;

  /// No description provided for @toolsConvertFromPdf.
  ///
  /// In en, this message translates to:
  /// **'Convert from PDF'**
  String get toolsConvertFromPdf;

  /// No description provided for @toolPdfToPowerPoint.
  ///
  /// In en, this message translates to:
  /// **'PDF to PowerPoint'**
  String get toolPdfToPowerPoint;

  /// No description provided for @toolTxtToPdf.
  ///
  /// In en, this message translates to:
  /// **'TXT to PDF'**
  String get toolTxtToPdf;

  /// No description provided for @toolImagesToPdf.
  ///
  /// In en, this message translates to:
  /// **'Images to PDF'**
  String get toolImagesToPdf;

  /// No description provided for @toolsOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get toolsOthers;

  /// No description provided for @toolPdfToWord.
  ///
  /// In en, this message translates to:
  /// **'PDF to Word'**
  String get toolPdfToWord;

  /// No description provided for @toolSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get toolSplit;

  /// No description provided for @toolMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get toolMerge;

  static const _mergeStrings = <String, List<String>>{
    'en': ['Clear','Long press and drag to rearrange the order.','Add PDF File','Show Pages','Page','pages','Merged PDF saved to your library.','Could not merge these PDF pages.','Could not open this PDF.'],
    'de': ['Leeren','Lange drücken und ziehen, um die Reihenfolge zu ändern.','PDF-Datei hinzufügen','Seiten anzeigen','Seite','Seiten','Zusammengeführte PDF in der Bibliothek gespeichert.','PDF-Seiten konnten nicht zusammengeführt werden.','Diese PDF konnte nicht geöffnet werden.'],
    'es': ['Borrar','Mantén pulsado y arrastra para cambiar el orden.','Añadir archivo PDF','Mostrar páginas','Página','páginas','PDF combinada guardada en tu biblioteca.','No se pudieron combinar estas páginas PDF.','No se pudo abrir este PDF.'],
    'fr': ['Effacer','Maintenez appuyé et faites glisser pour modifier l’ordre.','Ajouter un fichier PDF','Afficher les pages','Page','pages','Le PDF fusionné a été enregistré dans votre bibliothèque.','Impossible de fusionner ces pages PDF.','Impossible d’ouvrir ce PDF.'],
    'it': ['Cancella','Tieni premuto e trascina per modificare l’ordine.','Aggiungi file PDF','Mostra pagine','Pagina','pagine','PDF unito salvato nella raccolta.','Impossibile unire queste pagine PDF.','Impossibile aprire questo PDF.'],
    'ja': ['クリア','長押ししてドラッグすると順序を変更できます。','PDFファイルを追加','ページを表示','ページ','ページ','結合したPDFをライブラリに保存しました。','PDFページを結合できませんでした。','このPDFを開けませんでした。'],
    'ko': ['지우기','길게 누른 후 드래그하여 순서를 변경하세요.','PDF 파일 추가','페이지 표시','페이지','페이지','병합된 PDF를 라이브러리에 저장했습니다.','PDF 페이지를 병합할 수 없습니다.','이 PDF를 열 수 없습니다.'],
    'nl': ['Wissen','Houd ingedrukt en sleep om de volgorde te wijzigen.','PDF-bestand toevoegen','Pagina’s tonen','Pagina','pagina’s','Samengevoegde PDF opgeslagen in je bibliotheek.','Deze PDF-pagina’s konden niet worden samengevoegd.','Deze PDF kon niet worden geopend.'],
    'pt': ['Limpar','Toque e segure, depois arraste para reordenar.','Adicionar arquivo PDF','Mostrar páginas','Página','páginas','PDF mesclado salvo na biblioteca.','Não foi possível mesclar estas páginas do PDF.','Não foi possível abrir este PDF.'],
    'ru': ['Очистить','Нажмите и удерживайте, затем перетащите для изменения порядка.','Добавить PDF-файл','Показать страницы','Страница','страниц','Объединённый PDF сохранён в библиотеке.','Не удалось объединить страницы PDF.','Не удалось открыть этот PDF.'],
    'zh': ['清除','长按并拖动以调整顺序。','添加 PDF 文件','显示页面','页','页','合并后的 PDF 已保存到资料库。','无法合并这些 PDF 页面。','无法打开此 PDF。'],
  };
  String _mergeText(int index) => (_mergeStrings[localeName] ?? _mergeStrings['en']!)[index];
  String get mergeClear => _mergeText(0);
  String get mergeDragHint => _mergeText(1);
  String get addPdfFile => _mergeText(2);
  String get showPages => _mergeText(3);
  String get mergePage => _mergeText(4);
  String get mergePages => _mergeText(5);
  String get mergeSavedToLibrary => _mergeText(6);
  String get mergeFailed => _mergeText(7);
  String get mergeOpenFailed => _mergeText(8);

  static const _reduceStrings = <String, List<String>>{
    'en': ['High Level','Smaller size and lower quality','Medium Level','Medium size and balanced quality','Low Level','Larger size and higher quality','Reduce','This file is already optimized and can\'t be reduced further.','Could not reduce this PDF. It may be damaged or password-protected.','{original} to {reduced} ({percent}% smaller)'],
    'de': ['Hohe Stufe','Kleinere Datei und geringere Qualität','Mittlere Stufe','Mittlere Dateigröße und ausgewogene Qualität','Niedrige Stufe','Größere Datei und höhere Qualität','Verkleinern','Diese Datei ist bereits optimiert und kann nicht weiter verkleinert werden.','Diese PDF konnte nicht verkleinert werden. Sie ist möglicherweise beschädigt oder passwortgeschützt.','{original} auf {reduced} verkleinert ({percent}% kleiner)'],
    'es': ['Nivel alto','Menor tamaño y menor calidad','Nivel medio','Tamaño medio y calidad equilibrada','Nivel bajo','Mayor tamaño y mayor calidad','Reducir','Este archivo ya está optimizado y no se puede reducir más.','No se pudo reducir este PDF. Puede estar dañado o protegido con contraseña.','De {original} a {reduced} ({percent}% menos)'],
    'fr': ['Niveau élevé','Fichier plus petit et qualité inférieure','Niveau moyen','Taille moyenne et qualité équilibrée','Niveau faible','Fichier plus grand et meilleure qualité','Réduire','Ce fichier est déjà optimisé et ne peut pas être davantage réduit.','Impossible de réduire ce PDF. Il est peut-être endommagé ou protégé par un mot de passe.','De {original} à {reduced} ({percent} % de moins)'],
    'it': ['Livello alto','Dimensioni ridotte e qualità inferiore','Livello medio','Dimensioni medie e qualità equilibrata','Livello basso','Dimensioni maggiori e qualità superiore','Riduci','Questo file è già ottimizzato e non può essere ridotto ulteriormente.','Impossibile ridurre questo PDF. Potrebbe essere danneggiato o protetto da password.','Da {original} a {reduced} ({percent}% in meno)'],
    'ja': ['高レベル','サイズを小さく、画質を低く','中レベル','サイズと画質のバランス','低レベル','サイズを大きく、画質を高く','縮小','このファイルはすでに最適化されており、これ以上縮小できません。','PDFを縮小できませんでした。破損しているか、パスワードで保護されている可能性があります。','{original} から {reduced} に縮小（{percent}%削減）'],
    'ko': ['높은 수준','작은 파일 크기와 낮은 품질','중간 수준','중간 크기와 균형 잡힌 품질','낮은 수준','큰 파일 크기와 높은 품질','축소','이 파일은 이미 최적화되어 더 줄일 수 없습니다.','PDF를 줄일 수 없습니다. 파일이 손상되었거나 암호로 보호되어 있을 수 있습니다.','{original}에서 {reduced}로 축소됨 ({percent}% 감소)'],
    'nl': ['Hoog niveau','Kleiner bestand en lagere kwaliteit','Gemiddeld niveau','Gemiddelde grootte en gebalanceerde kwaliteit','Laag niveau','Groter bestand en hogere kwaliteit','Verkleinen','Dit bestand is al geoptimaliseerd en kan niet verder worden verkleind.','Deze PDF kon niet worden verkleind. Het bestand is mogelijk beschadigd of met een wachtwoord beveiligd.','Van {original} naar {reduced} ({percent}% kleiner)'],
    'pt': ['Nível alto','Arquivo menor e qualidade inferior','Nível médio','Tamanho médio e qualidade equilibrada','Nível baixo','Arquivo maior e qualidade superior','Reduzir','Este arquivo já está otimizado e não pode ser reduzido mais.','Não foi possível reduzir este PDF. Ele pode estar danificado ou protegido por senha.','De {original} para {reduced} ({percent}% menor)'],
    'ru': ['Высокий уровень','Меньший размер и более низкое качество','Средний уровень','Средний размер и сбалансированное качество','Низкий уровень','Больший размер и более высокое качество','Уменьшить','Этот файл уже оптимизирован и не может быть уменьшен.','Не удалось уменьшить PDF. Возможно, файл повреждён или защищён паролем.','С {original} до {reduced} (на {percent}% меньше)'],
    'zh': ['高质量压缩','文件更小，画质较低','中等压缩','文件大小和画质均衡','低压缩','文件较大，画质较高','压缩','此文件已优化，无法进一步缩小。','无法压缩此 PDF。文件可能已损坏或受密码保护。','从 {original} 缩小到 {reduced}（减少 {percent}%）'],
  };
  String _reduceText(int index) => (_reduceStrings[localeName] ?? _reduceStrings['en']!)[index];
  String get reduceHighLevel => _reduceText(0);
  String get reduceHighDescription => _reduceText(1);
  String get reduceMediumLevel => _reduceText(2);
  String get reduceMediumDescription => _reduceText(3);
  String get reduceLowLevel => _reduceText(4);
  String get reduceLowDescription => _reduceText(5);
  String get reduceAction => _reduceText(6);
  String get reduceAlreadyOptimized => _reduceText(7);
  String get reduceFailure => _reduceText(8);
  String get reduceOpen => const {
    'de': 'Öffnen', 'es': 'Abrir', 'fr': 'Ouvrir', 'it': 'Apri',
    'ja': '開く', 'ko': '열기', 'nl': 'Openen', 'pt': 'Abrir',
    'ru': 'Открыть', 'zh': '打开',
  }[localeName] ?? 'Open';

  static const _zipStrings = <String, List<String>>{
    'en': ['ZIP created: {count} files, {size}','Could not create this ZIP. A file may be missing or unreadable.','There is not enough free storage to create this ZIP.','{count} items','This ZIP file is damaged or could not be read.'],
    'de': ['ZIP erstellt: {count} Dateien, {size}','ZIP konnte nicht erstellt werden. Eine Datei fehlt möglicherweise.','Nicht genügend Speicherplatz für dieses ZIP.','{count} Elemente','Diese ZIP-Datei ist beschädigt oder konnte nicht gelesen werden.'],
    'es': ['ZIP creado: {count} archivos, {size}','No se pudo crear el ZIP. Puede faltar un archivo.','No hay suficiente espacio para crear el ZIP.','{count} elementos','Este ZIP está dañado o no se pudo leer.'],
    'fr': ['ZIP créé : {count} fichiers, {size}','Impossible de créer ce ZIP. Un fichier est peut-être manquant.','Espace insuffisant pour créer ce ZIP.','{count} éléments','Ce ZIP est endommagé ou illisible.'],
    'it': ['ZIP creato: {count} file, {size}','Impossibile creare lo ZIP. Potrebbe mancare un file.','Spazio insufficiente per creare lo ZIP.','{count} elementi','Questo ZIP è danneggiato o non può essere letto.'],
    'ja': ['ZIPを作成しました: {count}ファイル、{size}','ZIPを作成できませんでした。ファイルがないか読み取れない可能性があります。','ZIPを作成する空き容量が不足しています。','{count}件','ZIPファイルが破損しているか、読み取れません。'],
    'ko': ['ZIP 생성 완료: 파일 {count}개, {size}','ZIP을 만들 수 없습니다. 파일이 없거나 읽을 수 없습니다.','ZIP을 만들 저장 공간이 부족합니다.','항목 {count}개','ZIP 파일이 손상되었거나 읽을 수 없습니다.'],
    'nl': ['ZIP gemaakt: {count} bestanden, {size}','Deze ZIP kon niet worden gemaakt. Een bestand ontbreekt mogelijk.','Onvoldoende opslagruimte om deze ZIP te maken.','{count} items','Dit ZIP-bestand is beschadigd of kan niet worden gelezen.'],
    'pt': ['ZIP criado: {count} arquivos, {size}','Não foi possível criar o ZIP. Um arquivo pode estar ausente.','Não há espaço suficiente para criar este ZIP.','{count} itens','Este ZIP está danificado ou não pôde ser lido.'],
    'ru': ['ZIP создан: файлов {count}, {size}','Не удалось создать ZIP. Возможно, файл отсутствует или недоступен.','Недостаточно свободного места для создания ZIP.','Элементов: {count}','ZIP-файл повреждён или не может быть прочитан.'],
    'zh': ['ZIP 已创建：{count} 个文件，{size}','无法创建 ZIP。文件可能缺失或无法读取。','存储空间不足，无法创建 ZIP。','{count} 个项目','此 ZIP 文件已损坏或无法读取。'],
  };
  String _zipText(int index) => (_zipStrings[localeName] ?? _zipStrings['en']!)[index];
  String zipCreated(int count, String size) {
    if (count == 1) {
      final single = const {
        'en':'ZIP created: 1 file, {size}', 'de':'ZIP erstellt: 1 Datei, {size}',
        'es':'ZIP creado: 1 archivo, {size}', 'fr':'ZIP créé : 1 fichier, {size}',
        'it':'ZIP creato: 1 file, {size}', 'ja':'ZIPを作成しました: 1ファイル、{size}',
        'ko':'ZIP 생성 완료: 파일 1개, {size}', 'nl':'ZIP gemaakt: 1 bestand, {size}',
        'pt':'ZIP criado: 1 arquivo, {size}', 'ru':'ZIP создан: 1 файл, {size}',
        'zh':'ZIP 已创建：1 个文件，{size}',
      }[localeName] ?? 'ZIP created: 1 file, {size}';
      return single.replaceAll('{size}', size);
    }
    return _zipText(0).replaceAll('{count}', '$count').replaceAll('{size}', size);
  }
  String get zipFailure => _zipText(1);
  String get zipLowStorage => _zipText(2);
  String zipItemCount(int count) {
    if (count == 1) {
      return const {
        'en': '1 item', 'de': '1 Element', 'es': '1 elemento', 'fr': '1 élément',
        'it': '1 elemento', 'ja': '1件', 'ko': '항목 1개', 'nl': '1 item',
        'pt': '1 item', 'ru': '1 элемент', 'zh': '1 个项目',
      }[localeName] ?? '1 item';
    }
    return _zipText(3).replaceAll('{count}', '$count');
  }
  String get zipCorrupt => _zipText(4);
  String get zipRenameTitle => const {
    'de':'ZIP umbenennen','es':'Renombrar ZIP','fr':'Renommer le ZIP','it':'Rinomina ZIP',
    'ja':'ZIPの名前を変更','ko':'ZIP 이름 변경','nl':'ZIP hernoemen','pt':'Renomear ZIP',
    'ru':'Переименовать ZIP','zh':'重命名 ZIP',
  }[localeName] ?? 'Rename ZIP';
  String get zipDeleteTitle => const {
    'de':'ZIP löschen?','es':'¿Eliminar ZIP?','fr':'Supprimer le ZIP ?','it':'Eliminare lo ZIP?',
    'ja':'ZIPを削除しますか？','ko':'ZIP을 삭제할까요?','nl':'ZIP verwijderen?','pt':'Excluir ZIP?',
    'ru':'Удалить ZIP?','zh':'删除 ZIP？',
  }[localeName] ?? 'Delete ZIP?';
  String get zipActionFailure => const {
    'de':'Diese ZIP-Aktion konnte nicht abgeschlossen werden.','es':'No se pudo completar esta acción ZIP.',
    'fr':'Impossible de terminer cette action ZIP.','it':'Impossibile completare questa azione ZIP.',
    'ja':'ZIP操作を完了できませんでした。','ko':'ZIP 작업을 완료할 수 없습니다.',
    'nl':'Deze ZIP-actie kon niet worden voltooid.','pt':'Não foi possível concluir esta ação ZIP.',
    'ru':'Не удалось выполнить это действие с ZIP.','zh':'无法完成此 ZIP 操作。',
  }[localeName] ?? 'Could not complete this ZIP action.';
  String get zipEntryFailure => const {
    'de':'Dieser ZIP-Eintrag konnte nicht extrahiert werden.','es':'No se pudo extraer esta entrada ZIP.',
    'fr':'Impossible d’extraire cette entrée ZIP.','it':'Impossibile estrarre questa voce ZIP.',
    'ja':'ZIP内のファイルを展開できませんでした。','ko':'ZIP 항목을 추출할 수 없습니다.',
    'nl':'Dit ZIP-item kon niet worden uitgepakt.','pt':'Não foi possível extrair esta entrada ZIP.',
    'ru':'Не удалось извлечь этот элемент ZIP.','zh':'无法解压此 ZIP 条目。',
  }[localeName] ?? 'Could not extract this ZIP entry.';
  String reduceResultMessage(String original, String reduced, int percent) =>
      _reduceText(9).replaceAll('{original}', original).replaceAll('{reduced}', reduced).replaceAll('{percent}', '$percent');

  static const _splitStrings = <String, List<String>>{
    'en': ['Split PDF','Split every','page(s)','Enter a number from 1 to {max}','This PDF has only one page','Could not open this PDF. It may be damaged or password-protected.','Split complete','Cut after page {page}'],
    'de': ['PDF teilen','Teilen alle','Seite(n)','Gib eine Zahl von 1 bis {max} ein','Dieses PDF hat nur eine Seite','Dieses PDF konnte nicht geöffnet werden. Es ist möglicherweise beschädigt oder passwortgeschützt.','Aufteilung abgeschlossen','Nach Seite {page} teilen'],
    'es': ['Dividir PDF','Dividir cada','página(s)','Introduce un número del 1 al {max}','Este PDF solo tiene una página','No se pudo abrir este PDF. Puede estar dañado o protegido con contraseña.','División completada','Cortar después de la página {page}'],
    'fr': ['Diviser le PDF','Diviser toutes les','page(s)','Saisissez un nombre de 1 à {max}','Ce PDF ne contient qu’une page','Impossible d’ouvrir ce PDF. Il est peut-être endommagé ou protégé par un mot de passe.','Division terminée','Couper après la page {page}'],
    'it': ['Dividi PDF','Dividi ogni','pagina/e','Inserisci un numero da 1 a {max}','Questo PDF ha una sola pagina','Impossibile aprire questo PDF. Potrebbe essere danneggiato o protetto da password.','Suddivisione completata','Taglia dopo la pagina {page}'],
    'ja': ['PDFを分割','分割間隔','ページごと','1から{max}までの数を入力してください','このPDFは1ページのみです','PDFを開けませんでした。破損しているか、パスワードで保護されている可能性があります。','分割が完了しました','{page}ページの後で分割'],
    'ko': ['PDF 분할','분할 간격','페이지마다','1에서 {max} 사이의 숫자를 입력하세요','이 PDF는 한 페이지뿐입니다','PDF를 열 수 없습니다. 파일이 손상되었거나 암호로 보호되어 있을 수 있습니다.','분할 완료','{page}페이지 뒤에서 자르기'],
    'nl': ['PDF splitsen','Splits elke','pagina(’s)','Voer een getal van 1 tot {max} in','Deze PDF heeft maar één pagina','Deze PDF kan niet worden geopend. Het bestand is mogelijk beschadigd of met een wachtwoord beveiligd.','Splitsen voltooid','Splitsen na pagina {page}'],
    'pt': ['Dividir PDF','Dividir a cada','página(s)','Digite um número de 1 a {max}','Este PDF tem apenas uma página','Não foi possível abrir este PDF. Ele pode estar danificado ou protegido por senha.','Divisão concluída','Cortar após a página {page}'],
    'ru': ['Разделить PDF','Разделять каждые','стр. (страниц)','Введите число от 1 до {max}','В этом PDF только одна страница','Не удалось открыть PDF. Возможно, файл повреждён или защищён паролем.','Разделение завершено','Разрезать после страницы {page}'],
    'zh': ['拆分 PDF','每隔','页拆分','请输入 1 到 {max} 之间的数字','此 PDF 只有一页','无法打开此 PDF。文件可能已损坏或受密码保护。','拆分完成','在第 {page} 页后拆分'],
  };
  String _splitText(int index) => (_splitStrings[localeName] ?? _splitStrings['en']!)[index];
  String get splitPdfTitle => _splitText(0);
  String get splitEvery => _splitText(1);
  String get splitPageUnit => _splitText(2);
  String splitEveryHint(int max) =>
      _splitText(3).replaceAll('{max}', '$max');
  String get splitSinglePage => _splitText(4);
  String get splitOpenFailed => _splitText(5);
  String get splitComplete => _splitText(6);
  String splitCutAfterPage(int page) =>
      _splitText(7).replaceAll('{page}', '$page');

  /// No description provided for @toolMarkdownToPdf.
  ///
  /// In en, this message translates to:
  /// **'Markdown to PDF'**
  String get toolMarkdownToPdf;

  /// No description provided for @toolCompressToZip.
  ///
  /// In en, this message translates to:
  /// **'Compress to ZIP'**
  String get toolCompressToZip;

  /// No description provided for @toolPdfToJpg.
  ///
  /// In en, this message translates to:
  /// **'PDF to JPG'**
  String get toolPdfToJpg;

  /// No description provided for @toolPdfToTxt.
  ///
  /// In en, this message translates to:
  /// **'PDF to TXT'**
  String get toolPdfToTxt;

  /// No description provided for @toolPdfToExcel.
  ///
  /// In en, this message translates to:
  /// **'PDF to Excel'**
  String get toolPdfToExcel;

  /// No description provided for @toolPdfToRtf.
  ///
  /// In en, this message translates to:
  /// **'PDF to RTF'**
  String get toolPdfToRtf;

  /// No description provided for @toolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get toolsTitle;

  /// No description provided for @toolExcelToPdf.
  ///
  /// In en, this message translates to:
  /// **'Excel to PDF'**
  String get toolExcelToPdf;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @conversionContinueBackground.
  ///
  /// In en, this message translates to:
  /// **'Continue in background'**
  String get conversionContinueBackground;

  /// No description provided for @conversionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get conversionStop;

  /// No description provided for @conversionStopped.
  ///
  /// In en, this message translates to:
  /// **'Conversion stopped'**
  String get conversionStopped;

  /// No description provided for @deleteTaskQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this task?'**
  String get deleteTaskQuestion;

  /// No description provided for @okay.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okay;

  /// No description provided for @conversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion failed'**
  String get conversionFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @keepTrackConversion.
  ///
  /// In en, this message translates to:
  /// **'Keep track of conversion'**
  String get keepTrackConversion;

  /// No description provided for @conversionNotificationExplanation.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to see conversion progress while you use other apps. Your conversion will continue if you choose not to allow them.'**
  String get conversionNotificationExplanation;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @convertingFiles.
  ///
  /// In en, this message translates to:
  /// **'Converting files'**
  String get convertingFiles;

  /// No description provided for @convertingFileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Converting 1 file} other{Converting # files}}'**
  String convertingFileCount(num count);

  /// No description provided for @conversionComplete.
  ///
  /// In en, this message translates to:
  /// **'Conversion complete'**
  String get conversionComplete;

  /// No description provided for @officeOpenUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No installed app could open {fileName}. Install a compatible office or file viewer and try again.'**
  String officeOpenUnavailable(Object fileName);

  /// No description provided for @conversionStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start conversion: {error}'**
  String conversionStartFailed(Object error);

  /// No description provided for @conversionFileSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved.'**
  String get conversionFileSaved;

  /// No description provided for @conversionSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save file: {error}'**
  String conversionSaveFailed(Object error);

  /// No description provided for @selectAtLeastTwo.
  ///
  /// In en, this message translates to:
  /// **'Select at least 2 files'**
  String get selectAtLeastTwo;

  /// No description provided for @systemFiles.
  ///
  /// In en, this message translates to:
  /// **'System files'**
  String get systemFiles;

  /// No description provided for @noMatchingFiles.
  ///
  /// In en, this message translates to:
  /// **'No matching files in the app. Use System files to choose one.'**
  String get noMatchingFiles;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// No description provided for @cloudConversionConsent.
  ///
  /// In en, this message translates to:
  /// **'To convert this file, it will be uploaded to an online conversion service and deleted afterwards.'**
  String get cloudConversionConsent;

  /// No description provided for @cloudConversionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Office conversions upload your file to an online conversion service, which deletes it afterwards.'**
  String get cloudConversionPrivacy;

  /// No description provided for @cloudConversionAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get cloudConversionAgree;

  /// No description provided for @cloudConversionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cloudConversionCancel;

  /// No description provided for @cloudConversionDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily online conversion limit reached. Try again tomorrow.'**
  String get cloudConversionDailyLimit;

  /// No description provided for @cloudConversionTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File is larger than 20 MB.'**
  String get cloudConversionTooLarge;

  /// No description provided for @cloudConversionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file format is not supported.'**
  String get cloudConversionUnsupported;

  /// No description provided for @cloudConversionNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Connect and retry.'**
  String get cloudConversionNoInternet;

  /// No description provided for @cloudConversionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Online conversion failed. Please try again later.'**
  String get cloudConversionTryAgain;

  /// No description provided for @cloudConversionQuota.
  ///
  /// In en, this message translates to:
  /// **'Online conversion quota reached. Try again later.'**
  String get cloudConversionQuota;

  /// No description provided for @cloudConversionTimeout.
  ///
  /// In en, this message translates to:
  /// **'Conversion timed out. Please retry.'**
  String get cloudConversionTimeout;

  /// No description provided for @cloudConversionPasswordPdf.
  ///
  /// In en, this message translates to:
  /// **'This PDF is password-protected. Remove the password and retry.'**
  String get cloudConversionPasswordPdf;

  /// No description provided for @cloudNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Online conversion is not set up.'**
  String get cloudNotConfigured;

  /// No description provided for @cloudAppCheckUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No App Check token was available.'**
  String get cloudAppCheckUnavailable;

  /// No description provided for @cloudUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The conversion service did not authorize this request.'**
  String get cloudUnauthorized;

  /// No description provided for @cloudUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The file upload failed. Please retry.'**
  String get cloudUploadFailed;

  /// No description provided for @cloudServiceFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion failed on the service. Please retry.'**
  String get cloudServiceFailed;

  /// No description provided for @cloudDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The converted file could not be downloaded. Please retry.'**
  String get cloudDownloadFailed;

  /// No description provided for @cloudConversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversion failed. Please retry.'**
  String get cloudConversionFailed;

  /// No description provided for @conversionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details: step={step}, code={code}, host={host}'**
  String conversionDetails(Object code, Object host, Object step);

  /// No description provided for @conversionHttpStatus.
  ///
  /// In en, this message translates to:
  /// **'HTTP status: {status}'**
  String conversionHttpStatus(Object status);

  /// No description provided for @conversionException.
  ///
  /// In en, this message translates to:
  /// **'Exception: {type}'**
  String conversionException(Object type);

  /// No description provided for @conversionElapsed.
  ///
  /// In en, this message translates to:
  /// **'Elapsed: {milliseconds} ms'**
  String conversionElapsed(Object milliseconds);

  /// No description provided for @copyDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get copyDetails;

  /// No description provided for @detailsCopied.
  ///
  /// In en, this message translates to:
  /// **'Details copied'**
  String get detailsCopied;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version: {version}'**
  String appVersion(Object version);

  /// No description provided for @buildId.
  ///
  /// In en, this message translates to:
  /// **'Build {id}'**
  String buildId(Object id);

  /// No description provided for @currentTime.
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String currentTime(Object time);

  /// No description provided for @cloudConversionQuality.
  ///
  /// In en, this message translates to:
  /// **'Complex layouts may look different.'**
  String get cloudConversionQuality;

  /// No description provided for @cloudConversionDontShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show again'**
  String get cloudConversionDontShowAgain;

  /// No description provided for @offlineCorrupt.
  ///
  /// In en, this message translates to:
  /// **'This file is damaged or could not be read.'**
  String get offlineCorrupt;

  /// No description provided for @offlineLegacy.
  ///
  /// In en, this message translates to:
  /// **'This older Office format is not supported offline. Please use DOCX, XLSX, or PPTX.'**
  String get offlineLegacy;

  /// No description provided for @offlineEncrypted.
  ///
  /// In en, this message translates to:
  /// **'This Office file is encrypted or password-protected. Remove protection and retry.'**
  String get offlineEncrypted;

  /// No description provided for @offlineTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large to convert offline (limit: 20 MiB).'**
  String get offlineTooLarge;

  /// No description provided for @offlineUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file format is not supported for offline conversion.'**
  String get offlineUnsupported;

  /// No description provided for @offlineMissingGlyphs.
  ///
  /// In en, this message translates to:
  /// **'Some characters may not appear because no suitable font is available.'**
  String get offlineMissingGlyphs;

  /// No description provided for @offlineImagesSkipped.
  ///
  /// In en, this message translates to:
  /// **'Some embedded images were skipped because they exceed the offline image limits.'**
  String get offlineImagesSkipped;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'nl',
    'pt',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'nl':
      return AppLocalizationsNl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
