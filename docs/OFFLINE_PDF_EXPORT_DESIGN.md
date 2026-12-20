# Offline PDF export feasibility

Read-only source study. No converter, build, test or analyzer was run. All runtime results, fidelity, speed and memory measurements are UNVERIFIED.

## Capabilities

Versions come from `pubspec.lock` entries named below. Cache paths refer to `$LOCALAPPDATA/Pub/Cache/hosted/pub.dev/` followed by the package directory. Paths inside a package are relative to that directory.

| Package | Evidence and capability | Reuse / limits |
|---|---|---|
| syncfusion_flutter_pdf 33.2.13 | `lib/pdf.dart:58–66` exports text classes. `lib/src/pdf/implementation/exporting/pdf_text_extractor/pdf_text_extractor.dart:109–138` exposes extractText and extractTextLines. `text_line.dart:20–40` has wordCollection, bounds, fontName, fontStyle, fontSize, pageIndex and text. `text_word.dart:22–39` and `text_glyph.dart:17–32` expose bounds and font metadata. | Use lines and words. Font metadata may be missing or inferred from embedded font names. `pdf_text_extractor.dart:545–547,758–800,930–934,1350` contains bidi/Arabic handling. Logical Urdu order and glyph accuracy UNVERIFIED. |
| Syncfusion graphics | `lib/src/pdf/implementation/graphics/figures/pdf_path.dart:14` is a drawing path. `lib/src/pdf/implementation/pages/pdf_page.dart` exposes createTemplate. | No public high-level embedded-image or vector-line extraction API was established in the inspected page/extractor sources. Templates do not expose editable layout. Use rendered page images for visual fallback; native extraction UNVERIFIED. |
| pdfx 2.11.0 | `lib/src/renderer/interfaces/page.dart:26–79` exposes dimensions and render with pixel size, crop and format. | Raster pages only in the inspected interface. Text rectangles and object/image extraction UNVERIFIED. Close pages after use. Existing app uses rendering in `lib/services/converters/pdf_to_image_converter.dart:74–100`. |
| vendored pdfrx_engine 0.4.4 | `third_party/pdfrx_engine/lib/src/pdf_page.dart:17–90,115–116` exposes rotated dimensions, render, loadText and loadStructuredText. `lib/src/pdf_text.dart:10–48,154–202` defines charRects, fragments, bounds and direction. `lib/src/pdf_image.dart:7–20` requires disposal. | Alternative geometry and raster source. Fragment font metadata and a public page-object/image extraction API were not established. Do not rely on internal PDFium calls. Coordinate and rotation equivalence with Syncfusion UNVERIFIED. |
| google_mlkit_text_recognition 0.15.1 | `lib/src/text_recognizer.dart:8–44,47–80` lists latin, chinese, devanagiri, japanese, korean and block/line geometry. `README.md:88–116` documents default Latin and optional native dependencies. | No Arabic/Urdu script enum. Do not promise Urdu OCR. Verify installed native scripts and platform behavior on devices. Existing usage `lib/views/pdf_ocr_screen.dart` uses TextRecognizer. |
| archive 3.6.1 | `lib/src/zip_encoder.dart:65–81` provides ZipEncoder.encode. | Package ZIP parts for DOCX/PPTX. Encoding returns bytes; bound output memory. |
| xml 6.6.1 | `lib/src/xml/builder.dart:21` provides XmlBuilder; `lib/src/xml/nodes/document.dart:13` provides XmlDocument. | Build escaped XML nodes and parse generated XML for tests. XML validity alone does not validate OOXML relationships. |
| excel 4.0.6 | `lib/src/excel.dart:66,307,438,543–546` creates, encodes, appends and merges. `lib/src/sheet/sheet.dart:741,991,1209` includes merge, appendRow and setColumnWidth. `lib/src/sheet/cell_style.dart:5–40` supports fonts, alignment, borders and styles. | Prefer this writer for XLSX. Verify generated files in Excel/LibreOffice. Preserve text identifiers as strings. |

Existing offline Office-to-PDF is a useful design reference, not a reverse converter. `lib/services/converters/offline_office_parser.dart:19–64,71–204,369–428,565–690` parses Office inputs. `lib/services/converters/offline_office_pdf_converter.dart:90–128,179–364,367–538,542–688` reconstructs PDF pages. The parser and rendering logic cannot recover original Office files.

No new package is required for the proposed basic modes. No additional package size was estimated. Higher-fidelity OCR or layout engines would require a separate evaluation of platform support, license and installed size.

## Shared layout model

Proposed classes, not existing code

- PdfLayoutModel holds document metadata and a page count, with a page iterator rather than a list of all page contents.
- PdfLayoutPage stores index, width/height in points, rotation, coordinate transform and extraction confidence.
- PdfLayoutLine and PdfLayoutWord store text, normalized top-left bounds, font name/size and nullable bold/italic hints. Preserve source ordering and logical text separately from visual positions.
- PdfLayoutBlock represents paragraph, table or image fallback. PdfLayoutTable contains rows, columns and confidence. PdfExportOptions selects reflow or visual mode.

Proposed heuristics

1. Extract one page with Syncfusion extractTextLines using the same start/end page index. Normalize coordinates and rotation before grouping. Compare against rendered pages in tests.
2. Cluster words by overlapping vertical bounds and baseline tolerance proportional to median font size. Detect a persistent vertical whitespace gutter across many lines before splitting into two columns. Read each column top-to-bottom, respecting script direction. Full-width headings, sidebars and irregular layouts can defeat this.
3. Join adjacent lines when vertical spacing, indentation, alignment and font size are compatible. Break at large gaps, headings and list markers. Retain uncertain boundaries.
4. Detect table candidates when several adjacent rows have repeated left/right x positions within a tolerance scaled to font size. Require multiple columns and rows; cluster x anchors, assign words by overlap and mark ambiguous cells. Prose columns, merged cells, wrapped text and sparse tables cause false matches. Offer review or fallback to text.
5. Flag likely scanned pages when extracted text is sparse and a rendered page has visual content. Blank pages and vector outlines can look similar. OCR only flagged pages after rendering at a bounded resolution. Map OCR pixel boxes to page points. Latin and configured scripts only; flag unsupported Arabic-script OCR.
6. Detect Arabic-script code points and mixed-direction runs. Use paragraph direction and Unicode logical order where recoverable. Avoid reversing strings. Validate Urdu ligatures, punctuation and numbers against reference text.

Proposed processing boundaries

- Use a long-lived worker isolate for synchronous Syncfusion parsing and pure-Dart layout grouping. Pass a path, page ranges and serializable records. Open and dispose documents in the worker. Avoid transferring whole documents or retaining every page.
- Process one page at a time, emit progress and persist page fragments to temporary files. Limit bitmap resolution and keep at most one rendered page in flight. Dispose images and clean temporary files on cancel/error.
- Native pdfx/pdfrx/ML Kit calls may require platform initialization or supported isolate contexts. Verify platform behavior before moving plugin calls into compute(). Keep plugin work on a supported context and send compact results to the worker.
- Stream OOXML entries or use bounded batches where possible. archive ZipEncoder.encode and excel.encode can retain complete output in memory. A strict memory bound for 200 pages is UNVERIFIED until measured; split output or impose limits if necessary.

## Format designs

These are proposed formats, not implemented behavior. OOXML package structure and interoperability require validation in target applications.

### RTF

Reflow mode writes an RTF header, font table, paragraph groups and runs. Escape backslash and braces; encode non-ASCII as signed UTF-16 code units with `\uN?` and `\uc1`, including surrogate pairs. Use `\par`, `\page`, `\b`/`\b0`, `\i`/`\i0`, and RTL paragraph controls where appropriate. Simple tables can use `\trowd`, `\cell` and `\row`. Optional visual mode embeds rendered images with size limits. Existing RTF parser is in `lib/services/converters/offline_office_parser.dart:565–690`.

### DOCX

Create [Content_Types].xml, _rels/.rels, word/document.xml, word/_rels/document.xml.rels and word/styles.xml. Add content-type overrides and relationships for styles and optional word/media images. Use w:p, w:r, w:t with xml:space when needed, w:rPr for style hints, w:bidi and w:rtl for RTL, w:br for page breaks, and w:tbl for confident tables. Reflow mode prioritizes editable paragraphs. Visual mode inserts one page image per page with explicit dimensions; text becomes non-editable. Exact pagination and fonts are unreliable.

### PPTX

Create [Content_Types].xml, _rels/.rels, ppt/presentation.xml, ppt/_rels/presentation.xml.rels, ppt/slides/slideN.xml and slide relationships, plus a slide master, layout, theme and their relationship parts. Include media parts and content types when images are used. Set a common slide size from the first page in EMUs (1 point = 12700 EMU); fit differing page sizes without stretching. Position text boxes from normalized bounds. Offer image-only slides or a page image background with editable text overlays, avoiding duplicate visible text. Exact fonts and complex vector objects are unreliable. Existing PPTX parser reference `lib/services/converters/offline_office_parser.dart:71–204`.

### XLSX

Use Excel.createExcel, sheet creation, appendRow, CellStyle, merge and setColumnWidth. Default to a sheet per detected table, otherwise a sheet per page with line text. Derive column widths from x gaps, scaled to spreadsheet units, and cap widths. Preserve leading zeros and avoid treating arbitrary text as formulas. Merged cells require confidence in spanning boundaries. Unstructured prose does not become a meaningful spreadsheet automatically. Evidence: cached excel source paths above.

## Switching the tools

1. In `lib/services/converter_registry.dart:49–64,82–87`, explicitly register PdfToDocxConverter, PdfToXlsxConverter, PdfToPptxConverter and PdfToRtfConverter. Remove their IDs from _cloudToolIds and ensure the default SimulatedConverter cannot win.
2. In `lib/views/tools_page.dart:312–313,383–389`, gate cloud consent and quality notes on an explicit online route. Check the library conversion path at `lib/views/library_page.dart:1156–1177` too. Preserve consent for any remaining online route.
3. The local cloud counter is `lib/services/converters/cloudconvert_converter.dart:649–667`; its limit is 3 per local day in `lib/config/app_config.dart:8`. Do not reserve quota for offline jobs. Keep it for any enabled cloud path and leave server quotas independent.
4. Replace or condition the cloud privacy note at `lib/views/library_page.dart:1399` with accurate wording for the remaining online features. Update `lib/services/conversion_strings.dart:23–32,74,380` and relevant cloud strings in `lib/l10n/app_en.arb:202–231` and all locale ARBs. Add localized offline quality, scan and unsupported-script messages. Regenerate localization only during implementation.
5. Keep Firebase, App Check and AI features. They are separate from these four converter registrations. Leave libraryOfficePdf and its online behavior intact unless separately scoped.
6. Proposed compile-time flag `const enableOnlinePdfExport = bool.fromEnvironment('ONLINE_PDF_EXPORT', defaultValue: false)`. Only expose a separate explicit online option when enabled. Retain CloudConvertConverter for that path; do not register it for the four default IDs. A flag alone does not implement premium entitlement.
7. Add registry, routing, cancellation, output naming and consent/quota tests. Existing cloud mapping tests are in `test/cloudconvert_pure_test.dart:7–64`; preserve tests for optional online behavior.

## Implementation sequence

| Step | Effort | Acceptance tests to write |
|---|---|---|
| Prototype per-page extraction | Medium | Bounds, page indices, mixed fonts, rotation and empty pages |
| Layout grouping | Large | Single/two-column ordering, table anchors, false positives, RTL and mixed numerals |
| RTF writer | Small | Escaping, Unicode surrogate pairs, paragraph/page controls |
| DOCX writer | Medium | Parse all XML, resolve relationships, paragraph/run order and RTL |
| XLSX writer | Medium | Reopen workbook, check sheet names, widths, merges and string values |
| PPTX writer | Large | Parse parts and relationships, slide size and text box placement |
| OCR fallback | Large | Script availability, pixel-to-point mapping, empty recognition and cancellation |
| Routing and UI | Medium | All four offline routes, no cloud consent/quota, optional online route, localized messages |
| Device validation | Large | Open outputs in target apps, compare visual samples, measure memory on a 200-page file |

## Sample PDFs to provide

1. Simple selectable single-column text.
2. Table with borders, merged cells and numbers.
3. Two-column article with a full-width heading.
4. Scanned Latin document.
5. Selectable Urdu/Arabic with mixed English and numbers.
6. Large 200-page document with mixed page sizes.
7. Password-protected PDF for an explicit unsupported/handled outcome.
8. PDF with embedded photos and vector diagrams.
9. PDF with interactive form fields and filled values.
10. Rotated pages with mixed fonts and annotations.

## Risks and honest limits

PDF stores visual placement rather than the original Word, spreadsheet or presentation structure. Reading order, tables, fonts and editable shapes cannot be reliably recovered in general. Scanned Urdu recognition is unsupported by the inspected ML Kit script enum. Password handling, image extraction, complex scripts, forms, annotations, memory and output compatibility remain UNVERIFIED. Visual page images trade editability for appearance. No external Office application compatibility was tested.

## Open questions for me

- Prefer editable reflow or visual fidelity as the default for Word and PowerPoint?
- Should uncertain tables be exported as text or require user review?
- Should scanned Arabic/Urdu pages be rejected, kept as images or handled by a future OCR engine?
- Should the optional online mode remain hidden until a separate product decision?
- What maximum page count, file size and device memory budget should be supported?

## Inspection commands

Read-only commands used included `git status --short`, `Get-Content pubspec.lock`, `Get-Content third_party/pdfrx_engine/pubspec.yaml`, `Get-ChildItem third_party/pdfrx_engine -Name`, and source searches with `rg -n`, `rg -l`, and `Select-String` against the package cache, vendored engine, lib and proxy. One Windows wildcard search failed and was repeated with explicit paths. No Flutter, Gradle, pub get, analyzer or test commands were run.
