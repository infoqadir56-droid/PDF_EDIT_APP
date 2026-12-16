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
