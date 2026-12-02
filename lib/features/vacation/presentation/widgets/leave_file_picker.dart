import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:hr_app/core/common/leave_attachment.dart';
import 'package:hr_app/core/common/widgets/custom_snackbar.dart';

class LeaveFilePicker extends StatefulWidget {
  final List<PlatformFile> files;
  final ValueChanged<List<PlatformFile>> onChanged;
  final bool enabled;
  const LeaveFilePicker({
    super.key,
    required this.files,
    required this.onChanged,
    this.enabled = true,
  });
  @override
  State<LeaveFilePicker> createState() => _LeaveFilePickerState();
}

class _LeaveFilePickerState extends State<LeaveFilePicker> {
  bool _picking = false;
  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: LeaveUpload.mimeTypes.keys.toList(),
        allowMultiple: true,
      );
      if (!mounted || result == null || !widget.enabled) return;
      final files = [...widget.files, ...result.files];
      final error = LeaveUpload.validate(files);
      if (error != null) {
        CustomSnackBar.showError(context, message: error);
      } else {
        widget.onChanged(files);
      }
    } catch (_) {
      if (mounted)
        CustomSnackBar.showError(
          context,
          message: 'تعذر اختيار الملفات، حاول مرة أخرى',
        );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _preview(PlatformFile file) async {
    try {
      final result = await OpenFilex.open(
        file.path!,
        type: LeaveUpload.mimeTypes[file.extension?.toLowerCase()],
      );
      if (mounted && result.type != ResultType.done) {
        CustomSnackBar.showError(
          context,
          message: 'تعذر معاينة الملف، تأكد من وجود تطبيق يدعم هذا النوع',
        );
      }
    } catch (_) {
      if (mounted)
        CustomSnackBar.showError(context, message: 'تعذر معاينة الملف');
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed:
              widget.enabled &&
                  !_picking &&
                  widget.files.length < LeaveUpload.maxFiles
              ? _pick
              : null,
          icon: const Icon(Icons.attach_file),
          label: Text(
            _picking
                ? 'جاري اختيار الملفات...'
                : 'إرفاق ملفات (${widget.files.length}/5)',
          ),
        ),
        const Text('اختياري · PDF، JPG، PNG، WebP · حتى 10 ميجابايت لكل ملف'),
        for (var index = 0; index < widget.files.length; index++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.insert_drive_file_outlined),
            title: Text(
              widget.files[index].name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${(widget.files[index].size / (1024 * 1024)).toStringAsFixed(2)} MB · معاينة',
            ),
            onTap: widget.files[index].path == null
                ? null
                : () => _preview(widget.files[index]),
            trailing: IconButton(
              tooltip: 'حذف المرفق',
              icon: const Icon(Icons.close),
              onPressed: !widget.enabled
                  ? null
                  : () {
                      final files = [...widget.files]..removeAt(index);
                      widget.onChanged(files);
                    },
            ),
          ),
      ],
    ),
  );
}
