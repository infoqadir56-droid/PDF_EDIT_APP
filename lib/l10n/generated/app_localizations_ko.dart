// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Paper PDF';

  @override
  String get files => '파일';

  @override
  String get recents => 'Recents';

  @override
  String get settings => '설정';

  @override
  String get search => '검색';

  @override
  String get language => '언어';

  @override
  String get theme => '테마';

  @override
  String get feedback => '피드백';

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
  String get cancel => '취소';

  @override
  String get create => 'Create';

  @override
  String get send => '보내기';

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
  String get attachFiles => '파일 첨부';

  @override
  String get addMore => 'Add more';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noEditableText => 'No editable text on this page';

  @override
  String get copyText => 'Copy Text';

  @override
  String get delete => '삭제';

  @override
  String get edit => '편집';

  @override
  String get done => '완료';

  @override
  String get selectAll => '모두 선택';

  @override
  String selectedCount(Object count) {
    return 'Selected: $count';
  }

  @override
  String get saveAs => '다른 이름으로 저장';

  @override
  String get move => '이동';

  @override
  String get more => '더보기';

  @override
  String get share => '공유';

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
  String get toolPdfToPng => 'PDF를 PNG로';

  @override
  String get toolExtractPages => '페이지 추출';

  @override
  String get toolPowerPointToPdf => 'PowerPoint를 PDF로';

  @override
  String get toolsConvertToPdf => 'PDF로 변환';

  @override
  String get toolReduceFileSize => '파일 크기 줄이기';

  @override
  String get toolRtfToPdf => 'RTF를 PDF로';

  @override
  String get toolCropPages => '페이지 자르기';

  @override
  String get toolWordToPdf => 'Word를 PDF로';

  @override
  String get toolsConvertFromPdf => 'PDF에서 변환';

  @override
  String get toolPdfToPowerPoint => 'PDF를 PowerPoint로';

  @override
  String get toolTxtToPdf => 'TXT를 PDF로';

  @override
  String get toolImagesToPdf => '이미지를 PDF로';

  @override
  String get toolsOthers => '기타';

  @override
  String get toolPdfToWord => 'PDF를 Word로';

  @override
  String get toolSplit => '분할';

  @override
  String get toolMerge => '병합';

  @override
  String get toolMarkdownToPdf => 'Markdown을 PDF로';

  @override
  String get toolCompressToZip => 'ZIP으로 압축';

  @override
  String get toolPdfToJpg => 'PDF를 JPG로';

  @override
  String get toolPdfToTxt => 'PDF를 TXT로';

  @override
  String get toolPdfToExcel => 'PDF를 Excel로';

  @override
  String get toolPdfToRtf => 'PDF를 RTF로';

  @override
  String get toolsTitle => '도구';

  @override
  String get toolExcelToPdf => 'Excel을 PDF로';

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
  String get cloudNotConfigured => '온라인 변환이 설정되지 않았습니다.';

  @override
  String get cloudAppCheckUnavailable => 'App Check 토큰을 사용할 수 없습니다.';

  @override
  String get cloudUnauthorized => '변환 서비스가 이 요청을 승인하지 않았습니다.';

  @override
  String get cloudUploadFailed => '파일 업로드에 실패했습니다. 다시 시도하세요.';

  @override
  String get cloudServiceFailed => '변환 서비스에서 변환에 실패했습니다.';

  @override
  String get cloudDownloadFailed => '변환된 파일을 다운로드할 수 없습니다.';

  @override
  String get cloudConversionFailed => '변환에 실패했습니다. 다시 시도하세요.';

  @override
  String conversionDetails(Object code, Object host, Object step) {
    return '세부정보: 단계=$step, 코드=$code, 호스트=$host';
  }

  @override
  String conversionHttpStatus(Object status) {
    return 'HTTP 상태: $status';
  }

  @override
  String conversionException(Object type) {
    return '예외: $type';
  }

  @override
  String conversionElapsed(Object milliseconds) {
    return '경과 시간: ${milliseconds}ms';
  }

  @override
  String get copyDetails => '세부정보 복사';

  @override
  String get detailsCopied => '세부정보를 복사했습니다';

  @override
  String appVersion(Object version) {
    return '버전: $version';
  }

  @override
  String buildId(Object id) {
    return '빌드 $id';
  }

  @override
  String currentTime(Object time) {
    return '시간: $time';
  }

  @override
  String get cloudConversionQuality => 'Complex layouts may look different.';

  @override
  String get cloudConversionDontShowAgain => 'Don\'t show again';

  @override
  String get offlineCorrupt => '파일이 손상되었거나 읽을 수 없습니다.';

  @override
  String get offlineLegacy =>
      '이전 Office 형식은 오프라인에서 지원되지 않습니다. DOCX, XLSX 또는 PPTX를 사용하세요.';

  @override
  String get offlineEncrypted => 'Office 파일이 암호화되었거나 비밀번호로 보호되어 있습니다.';

  @override
  String get offlineTooLarge => '오프라인 변환에 파일이 너무 큽니다(한도: 20MiB).';

  @override
  String get offlineUnsupported => '이 형식은 오프라인 변환을 지원하지 않습니다.';

  @override
  String get offlineMissingGlyphs => '적절한 글꼴이 없어 일부 문자가 표시되지 않을 수 있습니다.';

  @override
  String get offlineImagesSkipped => '오프라인 이미지 제한을 초과한 일부 포함 이미지가 생략되었습니다.';

  @override
  String get cropPage => '페이지';
  @override
  String get cropRestore => '복원';
  @override
  String get cropApplyAll => '모든 페이지에 적용';
  @override
  String get cropDone => '완료';
  @override
  String get cropFailure => '이 PDF를 자를 수 없습니다. 파일이 손상되었거나 보호되었거나 지원되지 않을 수 있습니다.';

  @override
  String get extractAll => '전체';
  @override
  String extractSelectedCount(int count) => '{count}개 선택됨'.replaceAll('{count}', '$count');
  @override
  String get extractAction => '추출';
  @override
  String get extractFailure => '선택한 페이지를 추출할 수 없습니다. PDF가 손상되었거나 보호되어 있을 수 있습니다.';
}
