import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../leave_attachment.dart';
import '../../locator/service_locator.dart';
import '../../network/api_consumer.dart';
import 'custom_snackbar.dart';

class LeaveAttachmentsWidget extends StatefulWidget {
  final List<LeaveAttachment> attachments;
  const LeaveAttachmentsWidget({super.key, required this.attachments});
  @override
  State<LeaveAttachmentsWidget> createState() => _LeaveAttachmentsWidgetState();
}

class _LeaveAttachmentsWidgetState extends State<LeaveAttachmentsWidget> {
  final _opening = <int>{};

  Future<void> _open(LeaveAttachment attachment) async {
    setState(() => _opening.add(attachment.id));
    Directory? folder;
    try {
      folder = await (await getTemporaryDirectory()).createTemp('leave-');
      final extension = switch (attachment.mimeType) {
        'application/pdf' => 'pdf',
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
      final path = '${folder.path}/${attachment.id}.$extension';
      // Use our own API route so credentials never go to a returned external URL.
      final result = await sl<ApiConsumer>().downloadFile(
        path: '/employee/leave-attachments/${attachment.id}',
        savePath: path,
      );
      if (!mounted) return;
      if (!result.isSuccess) {
        final code = result.failure?.code;
        final message = switch (code) {
          'AUTH_ERROR' => 'انتهت الجلسة، يرجى تسجيل الدخول',
          'PERMISSION_ERROR' => 'ليس لديك صلاحية لفتح المرفق',
          'NOT_FOUND' => 'المرفق غير متاح',
          _ => result.failure?.message ?? 'تعذر تحميل المرفق',
        };
        CustomSnackBar.showError(context, message: message);
        await folder.delete(recursive: true);
        return;
      }
      final opened = await OpenFilex.open(path, type: attachment.mimeType);
      if (opened.type != ResultType.done && mounted) {
        CustomSnackBar.showError(
          context,
          message: 'تعذر فتح الملف، تأكد من وجود تطبيق يدعم هذا النوع',
        );
      }
    } catch (_) {
      if (mounted)
        CustomSnackBar.showError(
          context,
          message: 'تعذر فتح المرفق، حاول مرة أخرى',
        );
    } finally {
      if (mounted) setState(() => _opening.remove(attachment.id));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final attachment in widget.attachments)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            attachment.mimeType == 'application/pdf'
                ? Icons.picture_as_pdf
                : Icons.image_outlined,
          ),
          title: Text(
            attachment.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _opening.contains(attachment.id)
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.open_in_new),
          onTap: _opening.contains(attachment.id)
              ? null
              : () => _open(attachment),
        ),
    ],
  );
}
