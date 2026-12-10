import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/library_controller.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';
import 'tools_page.dart';

const appDisplayName = 'Paper PDF';

class ToolPickerConfig {
  const ToolPickerConfig({
    required this.extensions,
    this.multiple = false,
    this.minimum = 1,
    this.photos = false,
  });
  final List<String> extensions;
  final bool multiple, photos;
  final int minimum;
}

class ToolFilePickerPage extends StatefulWidget {
  const ToolFilePickerPage({
    super.key,
    required this.item,
    required this.config,
    required this.controller,
  });
  final ToolItem item;
  final ToolPickerConfig config;
  final LibraryController controller;
  @override
  State<ToolFilePickerPage> createState() => _ToolFilePickerPageState();
}

class _ToolFilePickerPageState extends State<ToolFilePickerPage> {
  final Map<String, String> selected = {};
  final Set<String> expanded = {};
  bool get valid => selected.length >= widget.config.minimum;
  bool matches(LibraryItem i) =>
      widget.config.extensions.isEmpty ||
      widget.config.extensions.contains(i.name.split('.').last.toLowerCase());
  Future<void> pick({bool photos = false}) async {
    try {
      if (photos) {
        final files = await ImagePicker().pickMultiImage();
        for (final f in files) {
          _add(f.path);
        }
      } else {
        final result = await FilePicker.platform.pickFiles(
          allowMultiple: widget.config.multiple,
          type: widget.config.extensions.isEmpty
              ? FileType.any
              : FileType.custom,
          allowedExtensions: widget.config.extensions.isEmpty
              ? null
              : widget.config.extensions,
        );
        for (final f in result?.files ?? <PlatformFile>[]) {
          if (f.path != null) {
            _add(f.path!);
          }
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to access these files. Check app permissions in Settings.',
            ),
          ),
        );
      }
    }
  }

  void _add(String path) {
    setState(() {
      if (!widget.config.multiple) selected.clear();
      selected[path] = path;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        theme = Theme.of(context),
        folders = widget.controller.items
            .where(
              (e) =>
                  e.kind == 'folder' && !e.name.toLowerCase().contains('trash'),
            )
            .toList();
    final files = widget.controller.items
        .where(
          (e) =>
              e.kind != 'folder' &&
              !e.path.startsWith('demo:') &&
              matches(e) &&
              File(e.path).existsSync(),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.item.label(l),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          _source(Icons.folder, l.systemFiles, () => pick(), theme),
          if (widget.config.photos)
            _source(
              Icons.photo_library_outlined,
              l.photos,
              () => pick(photos: true),
              theme,
            ),
          Container(
            width: double.infinity,
            color: theme.colorScheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Text('$appDisplayName files'),
          ),
          if (selected.isNotEmpty)
            ...selected.keys.map(
              (p) => ListTile(
                title: Text(p.split(Platform.pathSeparator).last),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => selected.remove(p)),
                ),
              ),
            ),
          Expanded(
            child: files.isEmpty && folders.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l.noMatchingFiles),
                    ),
                  )
                : ListView.builder(
                    itemCount: folders.length + files.length,
                    itemBuilder: (context, index) {
                      if (index < folders.length) {
                        final f = folders[index];
                        final isExpanded = expanded.contains(f.id);
                        return Column(
                          children: [
                            ListTile(
                              minTileHeight: 60,
                              leading: Icon(
                                isExpanded
                                    ? Icons.expand_more
                                    : Icons.chevron_right,
                              ),
                              title: Row(
                                children: [
                                  const Icon(
                                    Icons.folder,
                                    color: Color(0xff54b8e8),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(child: Text(f.name)),
                                ],
                              ),
                              onTap: () => setState(
                                () => isExpanded
                                    ? expanded.remove(f.id)
                                    : expanded.add(f.id),
                              ),
                            ),
                            if (isExpanded)
                              ...files
                                  .where(
                                    (x) => x.path.startsWith(
                                      '${f.path}${Platform.pathSeparator}',
                                    ),
                                  )
                                  .map((x) => _fileRow(x, theme, indent: 36)),
                          ],
                        );
                      }
                      final file = files[index - folders.length];
                      if (folders.any(
                        (f) =>
                            expanded.contains(f.id) &&
                            file.path.startsWith(
                              '${f.path}${Platform.pathSeparator}',
                            ),
                      )) {
                        return const SizedBox.shrink();
                      }
                      return _fileRow(file, theme);
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            onPressed: valid
                ? () => Navigator.pop(context, selected.values.toList())
                : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
            ),
            child: Text(
              widget.config.multiple
                  ? '${l.confirm} (${selected.length})'
                  : l.confirm,
            ),
          ),
        ),
      ),
    );
  }

  Widget _source(
    IconData icon,
    String text,
    VoidCallback tap,
    ThemeData theme,
  ) => Material(
    color: theme.colorScheme.surfaceContainerHigh,
    child: ListTile(
      minTileHeight: 80,
      leading: Icon(icon, size: 40, color: const Color(0xff54b8e8)),
      title: Text(text, style: const TextStyle(fontSize: 18)),
      onTap: tap,
    ),
  );
  Widget _fileRow(LibraryItem f, ThemeData theme, {double indent = 0}) {
    final active = selected.containsKey(f.path),
        ext = f.name.split('.').last.toLowerCase();
    final color = switch (ext) {
      'doc' || 'docx' => const Color(0xff398ed8),
      'xls' || 'xlsx' => const Color(0xff45a878),
      'ppt' || 'pptx' => const Color(0xffe8754d),
      'txt' => const Color(0xffef9c30),
      'rtf' => const Color(0xff9270c9),
      'pdf' => const Color(0xffdf5555),
      _ => const Color(0xff77818e),
    };
    return ListTile(
      contentPadding: EdgeInsets.only(left: 16 + indent, right: 16),
      minTileHeight: 64,
      tileColor: active ? theme.colorScheme.primaryContainer : null,
      leading: Icon(Icons.insert_drive_file, color: color, size: 32),
      title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: active
          ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
          : null,
      onTap: () => setState(() {
        if (widget.config.multiple && active) {
          selected.remove(f.path);
        } else {
          if (!widget.config.multiple) {
            selected.clear();
          }
          selected[f.path] = f.path;
        }
      }),
    );
  }
}
