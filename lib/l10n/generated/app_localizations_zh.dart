// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => '文件';

  @override
  String get recents => 'Recents';

  @override
  String get settings => '设置';

  @override
  String get search => '搜索';

  @override
  String get language => '语言';

  @override
  String get theme => '主题';

  @override
  String get feedback => '反馈';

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
  String get cancel => '取消';

  @override
  String get create => 'Create';

  @override
  String get send => '发送';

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
  String get attachFiles => '添加附件';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => '删除';

  @override
  String get edit => '编辑';

  @override
  String get done => '完成';

  @override
  String get selectAll => '全选';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => '另存为';

  @override
  String get move => '移动';

  @override
  String get more => '更多';

  @override
  String get share => '分享';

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
  String get toolPdfToPng => 'PDF 转 PNG';

  @override
  String get toolExtractPages => '提取页面';

  @override
  String get toolPowerPointToPdf => 'PowerPoint 转 PDF';

  @override
  String get toolsConvertToPdf => '转换为 PDF';

  @override
  String get toolReduceFileSize => '压缩文件大小';

  @override
  String get toolRtfToPdf => 'RTF 转 PDF';

  @override
  String get toolCropPages => '裁剪页面';

  @override
  String get toolWordToPdf => 'Word 转 PDF';

  @override
  String get toolsConvertFromPdf => '从 PDF 转换';

  @override
  String get toolPdfToPowerPoint => 'PDF 转 PowerPoint';

  @override
  String get toolTxtToPdf => 'TXT 转 PDF';

  @override
  String get toolImagesToPdf => '图片转 PDF';

  @override
  String get toolsOthers => '其他';

  @override
  String get toolPdfToWord => 'PDF 转 Word';

  @override
  String get toolSplit => '拆分';

  @override
  String get toolMerge => '合并';

  @override
  String get toolMarkdownToPdf => 'Markdown 转 PDF';

  @override
  String get toolCompressToZip => '压缩为 ZIP';

  @override
  String get toolPdfToJpg => 'PDF 转 JPG';

  @override
  String get toolPdfToTxt => 'PDF 转 TXT';

  @override
  String get toolPdfToExcel => 'PDF 转 Excel';

  @override
  String get toolPdfToRtf => 'PDF 转 RTF';

  @override
  String get toolsTitle => '工具';

  @override
  String get toolExcelToPdf => 'Excel 转 PDF';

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
  String get offlineCorrupt => '文件已损坏或无法读取。';

  @override
  String get offlineLegacy => '离线不支持此旧版 Office 格式，请使用 DOCX、XLSX 或 PPTX。';

  @override
  String get offlineEncrypted => '此 Office 文件已加密或受密码保护。';

  @override
  String get offlineTooLarge => '文件过大，无法离线转换（上限：20 MiB）。';

  @override
  String get offlineUnsupported => '离线转换不支持此文件格式。';

  @override
  String get offlineMissingGlyphs => '由于没有合适的字体，部分字符可能无法显示。';

  @override
  String get offlineImagesSkipped => '部分嵌入图片超出离线限制，已跳过。';

  @override
  String get cropPage => '页面';
  @override
  String get cropRestore => '恢复';
  @override
  String get cropApplyAll => '应用到所有页面';
  @override
  String get cropDone => '完成';
  @override
  String get cropFailure => '无法裁剪此 PDF。文件可能已损坏、受保护或不受支持。';

  @override
  String get extractAll => '全选';
  @override
  String extractSelectedCount(int count) => '已选择 {count} 页'.replaceAll('{count}', '$count');
  @override
  String get extractAction => '提取';
  @override
  String get extractFailure => '无法提取所选页面。PDF 可能已损坏或受保护。';
}
