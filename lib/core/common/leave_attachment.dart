import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';

class LeaveAttachment {
  final int id;
  final String name;
  final String mimeType;
  const LeaveAttachment({
    required this.id,
    required this.name,
    required this.mimeType,
  });

  factory LeaveAttachment.fromJson(Map<String, dynamic> json) =>
      LeaveAttachment(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        mimeType: (json['mime_type'] ?? '').toString(),
      );

  static List<LeaveAttachment> parse(dynamic json) => json is List
      ? json
            .map(
              (item) =>
                  LeaveAttachment.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList()
      : [];
}

class LeaveUpload {
  static const maxFiles = 5;
  static const maxBytes = 10 * 1024 * 1024;
  static const mimeTypes = {
    'pdf': 'application/pdf',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  static String? validate(List<PlatformFile> files) {
    if (files.length > maxFiles) return 'يمكن إرفاق 5 ملفات كحد أقصى';
    for (final file in files) {
      if (!mimeTypes.containsKey(file.extension?.toLowerCase())) {
        return '${file.name}: الملفات المسموحة PDF، JPG، PNG، WebP';
      }
      if (file.size > maxBytes)
        return '${file.name}: الحد الأقصى لحجم الملف 10 ميجابايت';
      if (file.path == null && file.bytes == null)
        return 'تعذر قراءة ${file.name}';
    }
    return null;
  }

  static Future<List<MultipartFile>> multipart(List<PlatformFile> files) async {
    final error = validate(files);
    if (error != null) throw ArgumentError(error);
    return Future.wait(
      files.map((file) async {
        final mime = DioMediaType.parse(
          mimeTypes[file.extension!.toLowerCase()]!,
        );
        if (file.bytes != null) {
          return MultipartFile.fromBytes(
            file.bytes!,
            filename: file.name,
            contentType: mime,
          );
        }
        return MultipartFile.fromFile(
          file.path!,
          filename: file.name,
          contentType: mime,
        );
      }),
    );
  }
}
