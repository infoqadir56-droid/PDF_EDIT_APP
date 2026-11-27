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
}
