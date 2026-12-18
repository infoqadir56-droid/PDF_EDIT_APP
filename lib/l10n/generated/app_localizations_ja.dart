// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => 'ファイル';

  @override
  String get recents => 'Recents';

  @override
  String get settings => '設定';

  @override
  String get search => '検索';

  @override
  String get language => '言語';

  @override
  String get theme => 'テーマ';

  @override
  String get feedback => 'フィードバック';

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
  String get cancel => 'キャンセル';

  @override
  String get create => 'Create';

  @override
  String get send => '送信';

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
  String get attachFiles => 'ファイルを添付';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => '削除';

  @override
  String get edit => '編集';

  @override
  String get done => '完了';

  @override
  String get selectAll => 'すべて選択';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => '名前を付けて保存';

  @override
  String get move => '移動';

  @override
  String get more => 'その他';

  @override
  String get share => '共有';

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
  String get toolPdfToPng => 'PDFからPNG';

  @override
  String get toolExtractPages => 'ページを抽出';

  @override
  String get toolPowerPointToPdf => 'PowerPointからPDF';

  @override
  String get toolsConvertToPdf => 'PDFに変換';

  @override
  String get toolReduceFileSize => 'ファイルサイズを縮小';

  @override
  String get toolRtfToPdf => 'RTFからPDF';

  @override
  String get toolCropPages => 'ページを切り抜く';

  @override
  String get toolWordToPdf => 'WordからPDF';

  @override
  String get toolsConvertFromPdf => 'PDFから変換';

  @override
  String get toolPdfToPowerPoint => 'PDFからPowerPoint';

  @override
  String get toolTxtToPdf => 'TXTからPDF';

  @override
  String get toolImagesToPdf => '画像からPDF';

  @override
  String get toolsOthers => 'その他';

  @override
  String get toolPdfToWord => 'PDFからWord';

  @override
  String get toolSplit => '分割';

  @override
  String get toolMerge => '結合';

  @override
  String get toolMarkdownToPdf => 'MarkdownからPDF';

  @override
  String get toolCompressToZip => 'ZIPに圧縮';

  @override
  String get toolPdfToJpg => 'PDFからJPG';

  @override
  String get toolPdfToTxt => 'PDFからTXT';

  @override
  String get toolPdfToExcel => 'PDFからExcel';

  @override
  String get toolPdfToRtf => 'PDFからRTF';

  @override
  String get toolsTitle => 'ツール';

  @override
  String get toolExcelToPdf => 'ExcelからPDF';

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
  String get cloudNotConfigured => 'オンライン変換が設定されていません。';

  @override
  String get cloudAppCheckUnavailable => 'App Check トークンを取得できませんでした。';

  @override
  String get cloudUnauthorized => '変換サービスにリクエストが拒否されました。';

  @override
  String get cloudUploadFailed => 'ファイルをアップロードできませんでした。再試行してください。';

  @override
  String get cloudServiceFailed => '変換サービスで変換に失敗しました。';

  @override
  String get cloudDownloadFailed => '変換後のファイルをダウンロードできませんでした。';

  @override
  String get cloudConversionFailed => '変換に失敗しました。再試行してください。';

  @override
  String conversionDetails(Object code, Object host, Object step) {
    return '詳細: ステップ=$step, コード=$code, ホスト=$host';
  }

  @override
  String conversionHttpStatus(Object status) {
    return 'HTTP ステータス: $status';
  }

  @override
  String conversionException(Object type) {
    return '例外: $type';
  }

  @override
  String conversionElapsed(Object milliseconds) {
    return '経過時間: $milliseconds ms';
  }

  @override
  String get copyDetails => '詳細をコピー';

  @override
  String get detailsCopied => '詳細をコピーしました';

  @override
  String appVersion(Object version) {
    return 'バージョン: $version';
  }

  @override
  String buildId(Object id) {
    return 'ビルド $id';
  }

  @override
  String currentTime(Object time) {
    return '時刻: $time';
  }

  @override
  String get cloudConversionQuality => 'Complex layouts may look different.';

  @override
  String get cloudConversionDontShowAgain => 'Don\'t show again';

  @override
  String get offlineCorrupt => 'ファイルが破損しているか、読み取れません。';

  @override
  String get offlineLegacy =>
      'この旧形式の Office ファイルはオフラインで変換できません。DOCX、XLSX、または PPTX をお使いください。';

  @override
  String get offlineEncrypted => 'この Office ファイルは暗号化またはパスワード保護されています。';

  @override
  String get offlineTooLarge => 'ファイルが大きすぎるためオフライン変換できません（上限: 20 MiB）。';

  @override
  String get offlineUnsupported => 'この形式はオフライン変換に対応していません。';

  @override
  String get offlineMissingGlyphs => '適切なフォントがないため、一部の文字が表示されない場合があります。';

  @override
  String get offlineImagesSkipped => 'オフラインの画像制限を超えたため、一部の埋め込み画像を省略しました。';

  @override
  String get cropPage => 'ページ';
  @override
  String get cropRestore => '元に戻す';
  @override
  String get cropApplyAll => 'すべてのページに適用';
  @override
  String get cropDone => '完了';
  @override
  String get cropFailure => 'このPDFをトリミングできません。破損、保護されているか、未対応の可能性があります。';

  @override
  String get extractAll => 'すべて';
  @override
  String extractSelectedCount(int count) => '{count} 件を選択'.replaceAll('{count}', '$count');
  @override
  String get extractAction => '抽出';
  @override
  String get extractFailure => '選択したページを抽出できませんでした。PDFが破損しているか、保護されている可能性があります。';
}
