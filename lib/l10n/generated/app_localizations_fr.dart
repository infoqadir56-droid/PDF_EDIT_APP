// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => 'Fichiers';

  @override
  String get recents => 'Recents';

  @override
  String get settings => 'Paramètres';

  @override
  String get search => 'Rechercher';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get feedback => 'Commentaires';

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
  String get cancel => 'Annuler';

  @override
  String get create => 'Create';

  @override
  String get send => 'Envoyer';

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
  String get attachFiles => 'Joindre des fichiers';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => 'Supprimer';

  @override
  String get edit => 'Modifier';

  @override
  String get done => 'Terminé';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => 'Enregistrer sous';

  @override
  String get move => 'Déplacer';

  @override
  String get more => 'Plus';

  @override
  String get share => 'Partager';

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
  String get toolPdfToPng => 'PDF vers PNG';

  @override
  String get toolExtractPages => 'Extraire des pages';

  @override
  String get toolPowerPointToPdf => 'PowerPoint vers PDF';

  @override
  String get toolsConvertToPdf => 'Convertir en PDF';

  @override
  String get toolReduceFileSize => 'Réduire la taille';

  @override
  String get toolRtfToPdf => 'RTF vers PDF';

  @override
  String get toolCropPages => 'Rogner les pages';

  @override
  String get toolWordToPdf => 'Word vers PDF';

  @override
  String get toolsConvertFromPdf => 'Convertir depuis PDF';

  @override
  String get toolPdfToPowerPoint => 'PDF vers PowerPoint';

  @override
  String get toolTxtToPdf => 'TXT vers PDF';

  @override
  String get toolImagesToPdf => 'Images vers PDF';

  @override
  String get toolsOthers => 'Autres';

  @override
  String get toolPdfToWord => 'PDF vers Word';

  @override
  String get toolSplit => 'Diviser';

  @override
  String get toolMerge => 'Fusionner';

  @override
  String get toolMarkdownToPdf => 'Markdown vers PDF';

  @override
  String get toolCompressToZip => 'Compresser en ZIP';

  @override
  String get toolPdfToJpg => 'PDF vers JPG';

  @override
  String get toolPdfToTxt => 'PDF vers TXT';

  @override
  String get toolPdfToExcel => 'PDF vers Excel';

  @override
  String get toolPdfToRtf => 'PDF vers RTF';

  @override
  String get toolsTitle => 'Outils';

  @override
  String get toolExcelToPdf => 'Excel vers PDF';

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
  String get cloudNotConfigured =>
      'La conversion en ligne n’est pas configurée.';

  @override
  String get cloudAppCheckUnavailable =>
      'Aucun jeton App Check n’est disponible.';

  @override
  String get cloudUnauthorized =>
      'Le service de conversion n’a pas autorisé cette demande.';

  @override
  String get cloudUploadFailed => 'Échec de l’envoi du fichier. Réessayez.';

  @override
  String get cloudServiceFailed =>
      'Le service n’a pas pu convertir le fichier.';

  @override
  String get cloudDownloadFailed =>
      'Le fichier converti n’a pas pu être téléchargé.';

  @override
  String get cloudConversionFailed => 'Échec de la conversion. Réessayez.';

  @override
  String conversionDetails(Object code, Object host, Object step) {
    return 'Détails : étape=$step, code=$code, hôte=$host';
  }

  @override
  String conversionHttpStatus(Object status) {
    return 'Statut HTTP : $status';
  }

  @override
  String conversionException(Object type) {
    return 'Exception : $type';
  }

  @override
  String conversionElapsed(Object milliseconds) {
    return 'Durée : $milliseconds ms';
  }

  @override
  String get copyDetails => 'Copier les détails';

  @override
  String get detailsCopied => 'Détails copiés';

  @override
  String appVersion(Object version) {
    return 'Version : $version';
  }

  @override
  String buildId(Object id) {
    return 'Build $id';
  }

  @override
  String currentTime(Object time) {
    return 'Heure : $time';
  }

  @override
  String get cloudConversionQuality => 'Complex layouts may look different.';

  @override
  String get cloudConversionDontShowAgain => 'Don\'t show again';

  @override
  String get offlineCorrupt => 'Ce fichier est endommagé ou illisible.';

  @override
  String get offlineLegacy =>
      'Ce format Office ancien n’est pas pris en charge hors ligne. Utilisez DOCX, XLSX ou PPTX.';

  @override
  String get offlineEncrypted =>
      'Ce fichier Office est chiffré ou protégé par un mot de passe.';

  @override
  String get offlineTooLarge =>
      'Ce fichier est trop volumineux pour une conversion hors ligne (limite : 20 Mio).';

  @override
  String get offlineUnsupported =>
      'Ce format n’est pas pris en charge pour la conversion hors ligne.';

  @override
  String get offlineMissingGlyphs =>
      'Certains caractères peuvent manquer, car aucune police adaptée n’est disponible.';

  @override
  String get offlineImagesSkipped =>
      'Certaines images intégrées ont été ignorées car elles dépassent les limites hors ligne.';

  @override
  String get cropPage => 'Page';
  @override
  String get cropRestore => 'Rétablir';
  @override
  String get cropApplyAll => 'Appliquer à toutes les pages';
  @override
  String get cropDone => 'Terminé';
  @override
  String get cropFailure => 'Impossible de recadrer ce PDF. Il est peut-être endommagé, protégé ou non pris en charge.';

  @override
  String get extractAll => 'Tout';
  @override
  String extractSelectedCount(int count) => '{count} sélectionnée(s)'.replaceAll('{count}', '$count');
  @override
  String get extractAction => 'Extraire';
  @override
  String get extractFailure => 'Impossible d’extraire les pages sélectionnées. Le PDF est peut-être endommagé ou protégé.';
}
