# Project status

Source-only audit. No builds, tests, analyzer or dependency installation were run. Runtime behavior, device quality and current CI results are UNVERIFIED. References below use repository-relative paths and line numbers.

## Tools matrix

Shared wiring for every row: `lib/views/tools_page.dart:54–120,240–325` defines cards, picker configuration and navigation. `lib/views/tool_file_picker_page.dart:12–21,38–66,98–105,207–223` defines defaults, device/library selection and confirmation. S = single, minimum 1; M = multiple, minimum 1 unless shown. Merge opens its own screen and adds one PDF at a time (`lib/views/pdf_merge_screen.dart:56–61`); its merge button requires pages (`:382`), not the picker minimum.

For conversion rows, Confirm starts `lib/services/conversion_manager.dart:56–73,114–128`, which calls the registry at `lib/services/converter_registry.dart:49–64`. Names use `lib/controllers/library_controller.dart:206–252`. O = offline, no cloud quota; C = internet/CloudConvert quota, daily limit UNVERIFIED here. All tests are NO (not run). Test abbreviations below are filenames under `test/`. Status describes source readiness only. NEEDS_TESTING means wired without runtime verification. PARTIAL identifies format/quality gaps.

| ID / label | Picker | Confirm action / evidence | Type | Implementation | Output / name | Internet / quota / daily | Limits | Tests / ran | Status |
|---|---|---|---|---|---|---|---|---|---|
| pdfWord / PDF to Word | pdf S | CloudConvertConverter, registry:60,82–87 | CLOUD_REAL | CloudConvert Worker | docx, stem_convert.docx | C | Layout depends on remote conversion; scans UNVERIFIED | cloudconvert_pure_test.dart / NO | NEEDS_TESTING |
| pdfExcel / PDF to Excel | pdf S | CloudConvertConverter, registry:60,82–87 | CLOUD_REAL | CloudConvert Worker | xlsx, stem_convert.xlsx | C | Table extraction and scans UNVERIFIED | cloudconvert_pure_test.dart / NO | NEEDS_TESTING |
| pdfPowerPoint / PDF to PowerPoint | pdf S | CloudConvertConverter, registry:60,82–87 | CLOUD_REAL | CloudConvert Worker | pptx, stem_convert.pptx | C | Slide fidelity UNVERIFIED | cloudconvert_pure_test.dart / NO | NEEDS_TESTING |
| pdfText / PDF to TXT | pdf S | PdfToTextConverter, registry:54 | OFFLINE_REAL | Syncfusion PDF text extractor, `lib/services/converters/pdf_to_text_converter.dart:20–40` | txt, stem_convert.txt | O | No OCR in this path; image-only PDFs may have no text | converters_test.dart / NO | NEEDS_TESTING |
| pdfRtf / PDF to RTF | pdf S | CloudConvertConverter, registry:60,82–87 | CLOUD_REAL | CloudConvert Worker | rtf, stem_convert.rtf | C | Remote layout and script fidelity UNVERIFIED | cloudconvert_pure_test.dart / NO | NEEDS_TESTING |
| pdfJpg / PDF to JPG | pdf S | PdfToImageConverter, registry:55 | OFFLINE_REAL | pdfx, `lib/services/converters/pdf_to_image_converter.dart:24–49,74–100` | jpg or folder of stem-page-NNN.jpg | O | 2x raster; memory and image quality | converters_test.dart / NO | NEEDS_TESTING |
| pdfPng / PDF to PNG | pdf S | PdfToImageConverter, registry:56 | OFFLINE_REAL | pdfx, same file:24–49,74–100 | png or folder of stem-page-NNN.png | O | 2x raster; memory | converters_test.dart / NO | NEEDS_TESTING |
| wordPdf / Word to PDF | doc, docx S | DocxToPdfConverter, registry:61 | PARTIAL | Syncfusion PDF, archive, xml; `lib/services/converters/offline_office_pdf_converter.dart:29–144,367–538` | pdf, stem_convert.pdf | O | DOCX subset; legacy DOC rejected; limited images, tables and fonts | offline_docx_converter_test.dart / NO | NEEDS_TESTING |
| excelPdf / Excel to PDF | xls, xlsx S | ExcelToPdfConverter, registry:62 | PARTIAL | excel, Syncfusion PDF; `lib/services/converters/offline_office_parser.dart:38–64`, office converter:276–364 | pdf, stem_convert.pdf | O | XLS rejected; sheets rendered as paginated cells, not Excel print layout | offline_office_converters_test.dart / NO | NEEDS_TESTING |
| powerPointPdf / PowerPoint to PDF | ppt, pptx S | PptxToPdfConverter, registry:63 | PARTIAL | archive, xml, Syncfusion PDF; `lib/services/converters/offline_office_parser.dart:71–204`, office converter:542–688 | pdf, stem_convert.pdf | O | PPT rejected; limited shapes, fonts and image formats | offline_pptx_converter_test.dart / NO | NEEDS_TESTING |
| textPdf / TXT to PDF | txt S | TextToPdfConverter, registry:52 | OFFLINE_REAL | pdf, `lib/services/converters/text_to_pdf_converter.dart:15–54` | pdf, stem_convert.pdf | O | Font availability and shaping UNVERIFIED | converters_test.dart / NO | NEEDS_TESTING |
| rtfPdf / RTF to PDF | rtf S | RtfToPdfConverter, registry:64 | PARTIAL | RTF parser and Syncfusion PDF; `lib/services/converters/offline_office_parser.dart:22–32,565–690`, office converter:179–272 | pdf, stem_convert.pdf | O | Basic text/styles; complex RTF layout, embedded objects and shaping UNVERIFIED | offline_office_converters_test.dart / NO | NEEDS_TESTING |
| markdownPdf / Markdown to PDF | md, markdown S | MarkdownToPdfConverter, registry:53 | OFFLINE_REAL | pdf, `lib/services/converters/markdown_to_pdf_converter.dart:13–37` | pdf, stem_convert.pdf | O | Markdown subset; complex layout and fonts UNVERIFIED | converters_test.dart / NO | NEEDS_TESTING |
| imagesPdf / Images to PDF | jpg, jpeg, png, webp, heic, bmp M | ImagesToPdfConverter, registry:51 | OFFLINE_REAL | pdf, `lib/services/converters/images_to_pdf_converter.dart:13–35` | pdf, stem_convert.pdf | O | Decoder support for each listed format UNVERIFIED; memory | converters_test.dart / NO | NEEDS_TESTING |
| merge / Merge | pdf S per add | `lib/views/pdf_merge_screen.dart:136–179` | OFFLINE_REAL | Syncfusion PDF templates | pdf, Merged_timestamp.pdf | O | Template reassembly may omit interactive elements; large files | None direct / NO | NEEDS_TESTING |
| split / Split | pdf S | `lib/views/pdf_split_screen.dart:127–160`, `lib/services/converters/split_converter.dart:96–147` | OFFLINE_REAL | Syncfusion PDF, isolate | folder stem Split, stem_start-end.pdf | O | Template reassembly; rotation/annotations UNVERIFIED | split_plan_test.dart / NO | NEEDS_TESTING |
| reduce / Reduce File Size | pdf S | `lib/views/tools_page.dart:292–304,319–359`, `lib/services/converters/reduce_converter.dart:18–133,162–218` | PARTIAL | Syncfusion PDF, pdfx rasterization | pdf, stem_reduced.pdf | O | Raster path can lose selectable text and image quality; savings not guaranteed | reduce_result_test.dart / NO | NEEDS_TESTING |
| zip / Compress to ZIP | any M | `lib/views/tools_page.dart:307–319`, `lib/services/converters/zip_converter.dart:17–93,118–190` | OFFLINE_REAL | Dart file streams and ZIP writer | zip, first-stem.zip with collision suffix | O | Free space, very large archives UNVERIFIED | zip_archive_utils_test.dart / NO | NEEDS_TESTING |
| extract / Extract Pages | pdf S | `lib/views/pdf_extract_screen.dart:77–107`, `lib/services/extract_pdf_service.dart:21–49` | OFFLINE_REAL | Syncfusion PDF templates | pdf, stem_extracted.pdf | O | Interactive elements and positioning need visual verification | None direct / NO | NEEDS_TESTING |
| crop / Crop Pages | pdf S | `lib/views/pdf_crop_screen.dart:123–159`, `lib/services/crop_pdf_service.dart:37–85` | PARTIAL | Syncfusion PDF templates | pdf, stem_cropped.pdf | O | Cropping clips content; annotation handling and rotated pages UNVERIFIED | None direct / NO | NEEDS_TESTING |

Office quality is reconstructed. DOCX parsing handles paragraphs, tables and selected images (`lib/services/converters/offline_office_parser.dart:369–428,484–560`); PPTX handles selected shapes, tables and PNG/JPEG images (`:261–359`). The renderer uses bundled Noto Sans Arabic and optional fallback (`lib/services/converters/offline_office_pdf_converter.dart:72–90,188–255,367–538,770–804`). It does not establish exact font, table or image fidelity. Input limit 20 MiB and expanded budget 100 MiB (`:14–15,46–56`). PDF to RTF is cloud-backed; RTF to PDF is offline.

## Direct answers

- Offline paths are all rows marked O, including the limited Office renderers. Their runtime success remains UNVERIFIED.
- Cloud quota paths are pdfWord, pdfExcel, pdfPowerPoint and pdfRtf (`lib/services/converter_registry.dart:60,82–87`).
- No visible card resolves to the simulated fallback after registry overrides (`lib/services/converter_registry.dart:49–64`). The placeholder writes text to the output path (`:19–43`); it remains registered as an initial default. No visible card was found unwired (`lib/views/tools_page.dart:85–120,240–325`).
- Office reconstruction, text extraction and raster reduction can change layout or text. RTL directions are set in the Office renderer (`lib/services/converters/offline_office_pdf_converter.dart:252–253,356–357,451–452`); Urdu/Arabic shaping quality is UNVERIFIED. Scanned text needs OCR outside the PDF-to-TXT path.

## Cloud conversion

The registry selects the cloud converter for four visible cards and libraryOfficePdf (`lib/services/converter_registry.dart:60,82–87`). Format pairs are in `lib/services/converters/cloudconvert_converter.dart:52–56`. The tool page requests consent before starting a cloud conversion (`lib/views/tools_page.dart:310–325`).

UNVERIFIED: deployed Worker behavior, quota, daily limit, failure responses and endpoint availability. Security-sensitive endpoint/token handling, App Check flow and committed-secret/history inspection are outside this audit's permitted scope. No secret values are included.

## Firebase and AI

Direct dependencies declared in `pubspec.yaml:56–58` are firebase_core, firebase_ai and firebase_app_check. Locked versions in `pubspec.lock:236–243,244–251,292–299` are 5.1.0, 0.5.1 and 5.1.0 respectively. firebase_auth 7.0.1 is also locked (`pubspec.lock:268–275`) but is absent from the direct dependency list. Firestore is absent from the inspected direct list and lock Firebase entries (`pubspec.yaml:43–64`, `pubspec.lock:236–315`).

AI uses FirebaseAI.googleAI with model gemini-3.8-flash (`lib/services/ai_service.dart:10–11,49–51`). Chat, summary and explain screens exist (`lib/views/pdf_ai_chat_screen.dart:402–488`, `lib/views/pdf_ai_summary_screen.dart:149–292`, `lib/views/pdf_ai_explain_sheet.dart:139–235`). Local daily count is 30, reset by local date (`lib/services/ai_service.dart:11,225–235`). Consent is persisted after agreement (`lib/services/ai_consent.dart:7–30`). Model availability and function-calling behavior are UNVERIFIED.

Both `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` are tracked according to `git ls-files` (no file contents inspected). Neither matched `git check-ignore -v`; tracked files can still match ignore rules without `--no-index`. App Check providers and token behavior are UNVERIFIED here.

## Build and CI

- `.github/workflows/build-apk.yml:3–19,24–52` runs on dispatch, pushes to main/master/develop and PRs to main/master. test_build defaults false. Tests precede APK builds (`:51–74`). APK artifact upload is best effort with one-day retention (`:76–84`); non-PR runs also invoke Appetize (`:86–95`). Actual publication UNVERIFIED.
- `.github/workflows/ios-simulator.yml:3–19,24–57,91–119` is dispatch-only, use_spm defaults true, selects Xcode 26.3 and macos-15-intel, installs pods and builds a debug simulator app. The zipped app is uploaded to rolling prerelease ios-simulator-latest with clobber. SPM and CocoaPods are both configured; actual CI resolution and linking UNVERIFIED.
- `ios/Podfile:1,29–38,41–54` sets iOS 15.5, installs Flutter pods and applies Flutter settings. Runner deployment targets are 15.5 (`ios/Runner.xcodeproj/project.pbxproj:357,484,535`). Debug and Release xcconfigs include Pods (`ios/Flutter/Debug.xcconfig:1–2`, `ios/Flutter/Release.xcconfig:1–2`). Workspace initially lists Runner (`ios/Runner.xcworkspace/contents.xcworkspacedata:1–7`); CI checks the post-install workspace (`ios-simulator.yml:61–82`). Plugin support warnings and linker success require CI verification.
- Android applicationId is com.abdulqadir.paperpdf (`android/app/build.gradle.kts:24`).
- Git log includes “ios pod-runner linker error” at 684b156 and “ios apk error” at 4989b4b. Commit titles do not establish current failures. No tracked *.log files found by `git ls-files '*.log' '*analyze*' '*test-results*'`. Latest analyze/test result UNVERIFIED.

## Code quality and localization

ARB key counts below exclude metadata and compare against `lib/l10n/app_en.arb` (234 keys). Evidence is each `lib/l10n/app_*.arb` file, all keys at top level. Missing keys are not proof of runtime failure.

| Locale | Keys | Missing |
|---|---:|---:|
| en | 234 | 0 |
| de, fr, it, ja, ko, nl, pt | 121 each | 118 each |
| es, ru, zh | 100 each | 134 each |

No TODO/FIXME line comments found in non-generated lib Dart files or tracked test Dart files by the searches below. SimulatedConverter occurs at `lib/services/converter_registry.dart:19–20,50`. No `package:flutter/material.dart` imports found in non-generated lib Dart files. Third-party and generated code excluded.

Hard-coded UI string counts are **heuristic candidates**, not an exhaustive count of user-facing strings. The scan counts lines containing a direct alphabetic literal in Text, SelectableText, Tooltip or tooltip/labelText/hintText/title/subtitle/message arguments. It can include non-UI text and miss interpolated or multiline strings. Paths below are relative to lib.

| File | Candidate lines |
|---|---:|
| views/library_page.dart | 42 |
| views/pdf_fill_sign_screen.dart | 23 |
| views/folder_contents_screen.dart | 14 |
| views/pdf_edit_screen.dart | 13 |
| views/pdf_edit_actions.dart | 11 |
| views/pdf_annotate_screen.dart | 10 |
| views/settings_feedback_screen.dart | 7 |
| services/conversion_notifications.dart | 6 |
| services/cloud_conversion_consent.dart | 6 |
| views/pdf_view_settings_screen.dart | 5 |

## Priorities

- P0 Android and iOS: release readiness UNVERIFIED until CI builds and device smoke tests pass. Test real output files, including multipage and rotated PDFs. iOS SPM resolution and simulator linking have previously failed according to the reported CI logs.
- P1: verify Office fidelity and clarify unsupported legacy extensions; test scanned, encrypted, RTL and large documents. Complete missing translations and check RTL layouts. Verify cloud service availability and quota separately.
- P2: replace heuristic literal strings, remove the unused simulated fallback, expand direct merge/extract/crop tests.

No visible SIMULATED or NOT_WIRED tool was identified. If the fallback becomes reachable, replace it with a real converter or reject unsupported formats. Effort medium to large depending on format.

## Commands and scope

No Flutter, Gradle, analyzer or test commands were run. Read-only PowerShell inspection used Get-ChildItem, Get-Content, Select-String, Resolve-Path, ConvertFrom-Json and Where-Object in compound commands. A Python-based read-only counting attempt failed because python.exe could not start; counts were recomputed in PowerShell.

Git commands used were `git status --short`, `git log -6 --oneline`, `git ls-files android/app/google-services.json ios/Runner/GoogleService-Info.plist`, `git check-ignore -v android/app/google-services.json ios/Runner/GoogleService-Info.plist`, `git grep -n -E '\\b(TODO|FIXME)\\b' -- 'lib/*.dart' 'test/*.dart'`, and `git ls-files '*.log' '*analyze*' '*test-results*'`. No secret-history search was performed.
