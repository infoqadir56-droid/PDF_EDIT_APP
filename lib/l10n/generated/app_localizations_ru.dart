// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => 'Файлы';

  @override
  String get recents => 'Recents';

  @override
  String get settings => 'Настройки';

  @override
  String get search => 'Поиск';

  @override
  String get language => 'Язык';

  @override
  String get theme => 'Тема';

  @override
  String get feedback => 'Отзыв';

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
  String get cancel => 'Отмена';

  @override
  String get create => 'Create';

  @override
  String get send => 'Отправить';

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
  String get attachFiles => 'Прикрепить файлы';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => 'Удалить';

  @override
  String get edit => 'Изменить';

  @override
  String get done => 'Готово';

  @override
  String get selectAll => 'Выбрать всё';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => 'Сохранить как';

  @override
  String get move => 'Переместить';

  @override
  String get more => 'Ещё';

  @override
  String get share => 'Поделиться';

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
  String get toolPdfToPng => 'PDF в PNG';

  @override
  String get toolExtractPages => 'Извлечь страницы';

  @override
  String get toolPowerPointToPdf => 'PowerPoint в PDF';

  @override
  String get toolsConvertToPdf => 'Конвертировать в PDF';

  @override
  String get toolReduceFileSize => 'Уменьшить размер';

  @override
  String get toolRtfToPdf => 'RTF в PDF';

  @override
  String get toolCropPages => 'Обрезать страницы';

  @override
  String get toolWordToPdf => 'Word в PDF';

  @override
  String get toolsConvertFromPdf => 'Конвертировать из PDF';

  @override
  String get toolPdfToPowerPoint => 'PDF в PowerPoint';

  @override
  String get toolTxtToPdf => 'TXT в PDF';

  @override
  String get toolImagesToPdf => 'Изображения в PDF';

  @override
  String get toolsOthers => 'Другое';

  @override
  String get toolPdfToWord => 'PDF в Word';

  @override
  String get toolSplit => 'Разделить';

  @override
  String get toolMerge => 'Объединить';

  @override
  String get toolMarkdownToPdf => 'Markdown в PDF';

  @override
  String get toolCompressToZip => 'Сжать в ZIP';

  @override
  String get toolPdfToJpg => 'PDF в JPG';

  @override
  String get toolPdfToTxt => 'PDF в TXT';

  @override
  String get toolPdfToExcel => 'PDF в Excel';

  @override
  String get toolPdfToRtf => 'PDF в RTF';

  @override
  String get toolsTitle => 'Инструменты';

  @override
  String get toolExcelToPdf => 'Excel в PDF';

  @override
  String get confirm => 'Confirm';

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
  String get selectAtLeastTwo => 'Select at least 2 files';

  @override
  String get systemFiles => 'System files';

  @override
  String get noMatchingFiles =>
      'No matching files in the app. Use System files to choose one.';

  @override
  String get selected => 'Selected';

  @override
  String get cloudConversionConsent =>
      'To convert this file, it will be uploaded to an online conversion service and deleted afterwards.';

  @override
  String get cloudConversionPrivacy =>
      'Office conversions upload your file to an online conversion service, which deletes it afterwards.';

  @override
  String get cloudConversionAgree => 'Agree';

  @override
  String get cloudConversionCancel => 'Cancel';

  @override
  String get cloudConversionDailyLimit =>
      'Daily online conversion limit reached. Try again tomorrow.';

  @override
  String get cloudConversionTooLarge => 'File is larger than 20 MB.';

  @override
  String get cloudConversionUnsupported => 'This file format is not supported.';

  @override
  String get cloudConversionNoInternet =>
      'No internet connection. Connect and retry.';

  @override
  String get cloudConversionTryAgain =>
      'Online conversion failed. Please try again later.';

  @override
  String get cloudConversionQuota =>
      'Online conversion quota reached. Try again later.';

  @override
  String get cloudConversionTimeout => 'Conversion timed out. Please retry.';

  @override
  String get cloudConversionPasswordPdf =>
      'This PDF is password-protected. Remove the password and retry.';

  @override
  String get cloudNotConfigured => 'Online conversion is not set up.';

  @override
  String get cloudAppCheckUnavailable => 'No App Check token was available.';

  @override
  String get cloudUnauthorized =>
      'The conversion service did not authorize this request.';

  @override
  String get cloudUploadFailed => 'The file upload failed. Please retry.';

  @override
  String get cloudServiceFailed =>
      'Conversion failed on the service. Please retry.';

  @override
  String get cloudDownloadFailed =>
      'The converted file could not be downloaded. Please retry.';

  @override
  String get cloudConversionFailed => 'Conversion failed. Please retry.';

  @override
  String conversionDetails(Object code, Object host, Object step) {
    return 'Details: step=$step, code=$code, host=$host';
  }

  @override
  String conversionHttpStatus(Object status) {
    return 'HTTP status: $status';
  }

  @override
  String conversionException(Object type) {
    return 'Exception: $type';
  }

  @override
  String conversionElapsed(Object milliseconds) {
    return 'Elapsed: $milliseconds ms';
  }

  @override
  String get copyDetails => 'Copy details';

  @override
  String get detailsCopied => 'Details copied';

  @override
  String appVersion(Object version) {
    return 'Version: $version';
  }

  @override
  String buildId(Object id) {
    return 'Build $id';
  }

  @override
  String currentTime(Object time) {
    return 'Time: $time';
  }

  @override
  String get cloudConversionQuality => 'Complex layouts may look different.';

  @override
  String get cloudConversionDontShowAgain => 'Don\'t show again';

  @override
  String get offlineCorrupt => 'Файл повреждён или не читается.';

  @override
  String get offlineLegacy =>
      'Этот старый формат Office не поддерживается офлайн. Используйте DOCX, XLSX или PPTX.';

  @override
  String get offlineEncrypted => 'Файл Office зашифрован или защищён паролем.';

  @override
  String get offlineTooLarge =>
      'Файл слишком велик для офлайн-конвертации (лимит: 20 МиБ).';

  @override
  String get offlineUnsupported =>
      'Этот формат не поддерживается для офлайн-конвертации.';

  @override
  String get offlineMissingGlyphs =>
      'Некоторые символы могут не отображаться: подходящий шрифт недоступен.';

  @override
  String get offlineImagesSkipped =>
      'Некоторые встроенные изображения пропущены из-за ограничений офлайн-обработки.';

  @override
  String get cropPage => 'Страница';
  @override
  String get cropRestore => 'Сбросить';
  @override
  String get cropApplyAll => 'Применить ко всем страницам';
  @override
  String get cropDone => 'Готово';
  @override
  String get cropFailure => 'Не удалось обрезать PDF. Возможно, файл повреждён, защищён или не поддерживается.';

  @override
  String get extractAll => 'Все';
  @override
  String extractSelectedCount(int count) => 'Выбрано: {count}'.replaceAll('{count}', '$count');
  @override
  String get extractAction => 'Извлечь';
  @override
  String get extractFailure => 'Не удалось извлечь выбранные страницы. Возможно, PDF повреждён или защищён.';
}
