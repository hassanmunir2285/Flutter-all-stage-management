import 'package:intl/intl.dart';

class FileModel {
  final String id;
  final String fileName;
  final String fileUrl;
  final String? description;
  final DateTime uploadedAt;
  final String status; // 'pending', 'completed', 'failed'
  final int? fileSize;
  final String? contentType;

  FileModel({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    this.description,
    required this.uploadedAt,
    this.status = 'completed',
    this.fileSize,
    this.contentType,
  });

  factory FileModel.fromJson(Map<String, dynamic> json) {
    return FileModel(
      id: json['id'].toString(),
      fileName: json['fileName'] as String? ?? 'Unknown',
      fileUrl: json['fileUrl'] as String? ?? '',
      description: json['description'] as String?,
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.parse(json['uploadedAt'].toString())
          : DateTime.now(),
      status: json['status'] as String? ?? 'completed',
      fileSize: json['fileSize'] as int?,
      contentType: json['contentType'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fileName': fileName,
    'fileUrl': fileUrl,
    'description': description,
    'uploadedAt': uploadedAt.toIso8601String(),
    'status': status,
    'fileSize': fileSize,
    'contentType': contentType,
  };

  FileModel copyWith({
    String? id,
    String? fileName,
    String? fileUrl,
    String? description,
    DateTime? uploadedAt,
    String? status,
    int? fileSize,
    String? contentType,
  }) => FileModel(
    id: id ?? this.id,
    fileName: fileName ?? this.fileName,
    fileUrl: fileUrl ?? this.fileUrl,
    description: description ?? this.description,
    uploadedAt: uploadedAt ?? this.uploadedAt,
    status: status ?? this.status,
    fileSize: fileSize ?? this.fileSize,
    contentType: contentType ?? this.contentType,
  );

  String get formattedDate =>
      DateFormat('MMM dd, yyyy - hh:mm a').format(uploadedAt);

  String get fileSizeDisplay {
    if (fileSize == null) return 'Unknown';
    if (fileSize! < 1024) return '${fileSize!} B';
    if (fileSize! < 1024 * 1024)
      return '${(fileSize! / 1024).toStringAsFixed(2)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
