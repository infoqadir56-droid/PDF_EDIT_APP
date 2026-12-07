// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => 'Dateien';

  @override
  String get recents => 'Recents';

  @override
  String get settings => 'Einstellungen';

  @override
  String get search => 'Suchen';

  @override
  String get language => 'Sprache';

  @override
  String get theme => 'Design';

  @override
  String get feedback => 'Feedback';

  @override
  String get auto => 'Auto';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get followUs => 'Follow Us';

  @override
  String get rate => 'Rate';

  @override
  String get importFrom => 'Import From';

  @override
  String get photos => 'Photos';

  @override
  String get createNew => 'Create New';

  @override
  String get createEmptyPdf => 'Create empty PDF';

  @override
  String get createNewFolder => 'Create new folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get create => 'Create';

  @override
  String get send => 'Senden';

  @override
  String get email => 'Email';

  @override
  String get name => 'Name';

  @override
  String get issue => 'Issue';

  @override
  String get issueHint =>
      'Describe the issue in detail. You could add attachments with the button below after a tap.';

  @override
  String get diagnostics => 'Send diagnostic data to help resolve issues';

  @override
  String get diagnosticsNote =>
      'Only app version, device model, OS version and app language are included.';

  @override
  String get attachFiles => 'Dateien anhängen';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => 'Löschen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get done => 'Fertig';

  @override
  String get selectAll => 'Alle auswählen';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => 'Speichern unter';

  @override
  String get move => 'Verschieben';

  @override
  String get more => 'Mehr';

  @override
  String get share => 'Teilen';

  @override
  String get rename => 'Rename';

  @override
  String get addToFavorites => 'Add to Favorites';

  @override
  String get removeFromFavorites => 'Remove from Favorites';

  @override
  String get yourLibraryEmpty => 'Your library is empty';

  @override
  String get tapPlusToAdd => 'Tap + to add a PDF or photo.';

  @override
  String get noRecentFiles => 'No recent files';

  @override
  String get noFavorites => 'No favorites yet';

  @override
  String get listView => 'List view';

  @override
  String get gridView => 'Grid view';

  @override
  String get sort => 'Sort';

  @override
  String get sendSuccess => 'Thank you. Your feedback is ready to send.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get aiChatTitle => 'Chat with PDF';

  @override
  String get aiNewChat => 'New chat';

  @override
  String get aiAskHint => 'Ask about this PDF';

  @override
  String get aiSuggestionSummary => 'Summarize this document';

  @override
  String get aiSuggestionPoints => 'What are the key points?';

  @override
  String get aiSuggestionEntities => 'List the dates, names and amounts';

  @override
  String get aiConsentTitle => 'Document privacy';

  @override
  String get aiConsentBody =>
      'To answer, parts of your document\'s text are sent to Google\'s Gemini service.';

  @override
  String get aiAgree => 'Agree';

  @override
  String get aiThinking => 'Thinking…';

  @override
  String get aiReading => 'Reading document…';

  @override
  String get aiNoText =>
      'No selectable text was found. This may be a scanned PDF.';

  @override
  String get aiPassword =>
      'This PDF is password protected. Unlock it, then try again.';

  @override
  String get aiNetwork =>
      'You appear to be offline. Check your connection and retry.';

  @override
  String get aiLimit => 'You have reached today\'s limit of 30 AI requests.';

  @override
  String get aiQuota =>
      'The AI service is busy or its usage limit was reached. Please try again later.';

  @override
  String get aiError => 'The answer could not be generated. Please retry.';

  @override
  String get aiRetry => 'Retry';

  @override
  String get aiRunOcr => 'Run OCR first';

  @override
  String get aiCopy => 'Copy';

  @override
  String get aiCopied => 'Copied';

  @override
  String get aiShare => 'Share';

  @override
  String get aiRegenerate => 'Regenerate';

  @override
  String get aiStop => 'Stop';

  @override
  String get aiEmptyTitle => 'Ask this document';

  @override
  String aiEmptySubtitle(Object fileName) {
    return 'Choose a suggestion or ask your own question about $fileName.';
  }

  @override
  String get aiSummarizeTitle => 'Summarize PDF';

  @override
  String get aiSummaryScope => 'Summary scope';

  @override
  String get aiWholeDocument => 'Whole document';

  @override
  String get aiCurrentPage => 'Current page';

  @override
  String get aiSummaryStyle => 'Style';

  @override
  String get aiShort => 'Short';

  @override
  String get aiDetailed => 'Detailed';

  @override
  String get aiBullets => 'Bullet points';

  @override
  String get aiGenerate => 'Generate summary';

  @override
  String get aiSaveText => 'Save as text file';

  @override
  String aiSavedText(Object path) {
    return 'Summary saved to $path';
  }

  @override
  String get aiExplain => 'Explain';

  @override
  String get aiExplainTitle => 'Explain selected text';

  @override
  String get aiTranslate => 'Translate';

  @override
  String get aiTranslateTo => 'Translate to';

  @override
  String get aiLanguageEnglish => 'English';

  @override
  String get aiLanguageUrdu => 'Urdu';

  @override
  String get aiLanguageArabic => 'Arabic';

  @override
  String get aiLanguageSpanish => 'Spanish';

  @override
  String get aiLanguageFrench => 'French';

  @override
  String get aiLanguageGerman => 'German';

  @override
  String get aiLanguageHindi => 'Hindi';

  @override
  String get aiChatEntrySubtitle =>
      'Ask questions or create a summary from this PDF.';

  @override
  String get aiSummarizeEntry => 'Summarize';

  @override
  String get toolPdfToPng => 'PDF zu PNG';

  @override
  String get toolExtractPages => 'Seiten extrahieren';

  @override
  String get toolPowerPointToPdf => 'PowerPoint zu PDF';

  @override
  String get toolsConvertToPdf => 'In PDF konvertieren';

  @override
  String get toolReduceFileSize => 'Dateigröße reduzieren';

  @override
  String get toolRtfToPdf => 'RTF zu PDF';

  @override
  String get toolCropPages => 'Seiten zuschneiden';

  @override
  String get toolWordToPdf => 'Word zu PDF';

  @override
  String get toolsConvertFromPdf => 'Aus PDF konvertieren';

  @override
  String get toolPdfToPowerPoint => 'PDF zu PowerPoint';

  @override
  String get toolTxtToPdf => 'TXT zu PDF';

  @override
  String get toolImagesToPdf => 'Bilder zu PDF';

  @override
  String get toolsOthers => 'Weitere';

  @override
  String get toolPdfToWord => 'PDF zu Word';

  @override
  String get toolSplit => 'Teilen';

  @override
  String get toolMerge => 'Zusammenführen';

  @override
  String get toolMarkdownToPdf => 'Markdown zu PDF';

  @override
  String get toolCompressToZip => 'Als ZIP komprimieren';

  @override
  String get toolPdfToJpg => 'PDF zu JPG';

  @override
  String get toolPdfToTxt => 'PDF zu TXT';

  @override
  String get toolPdfToExcel => 'PDF zu Excel';

  @override
  String get toolPdfToRtf => 'PDF zu RTF';

  @override
  String get toolsTitle => 'Werkzeuge';

  @override
  String get toolExcelToPdf => 'Excel zu PDF';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get conversionContinueBackground => 'Continue in background';

  @override
  String get conversionStop => 'Stop';

  @override
  String get conversionStopped => 'Conversion stopped';

  @override
  String get deleteTaskQuestion => 'Are you sure you want to delete this task?';

  @override
  String get okay => 'OK';

  @override
  String get conversionFailed => 'Conversion failed';

  @override
  String get retry => 'Retry';

  @override
  String get keepTrackConversion => 'Keep track of conversion';

  @override
  String get conversionNotificationExplanation =>
      'Allow notifications to see conversion progress while you use other apps. Your conversion will continue if you choose not to allow them.';

  @override
  String get notNow => 'Not now';

  @override
  String get continueLabel => 'Continue';

  @override
  String get convertingFiles => 'Converting files';

  @override
  String convertingFileCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Converting # files',
      one: 'Converting 1 file',
    );
    return '$_temp0';
  }

  @override
  String get conversionComplete => 'Conversion complete';

  @override
  String officeOpenUnavailable(Object fileName) {
    return 'No installed app could open $fileName. Install a compatible office or file viewer and try again.';
  }

  @override
  String conversionStartFailed(Object error) {
    return 'Could not start conversion: $error';
  }

  @override
  String get conversionFileSaved => 'File saved.';

  @override
  String conversionSaveFailed(Object error) {
    return 'Could not save file: $error';
  }

  @override
  String get selectAtLeastTwo => 'Wählen Sie mindestens 2 Dateien aus';

  @override
  String get systemFiles => 'Systemdateien';

  @override
  String get noMatchingFiles =>
      'Keine passenden Dateien in der App. Wählen Sie eine über Systemdateien aus.';

  @override
  String get selected => 'Ausgewählt';
}
