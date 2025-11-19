class UploadResponse {
  final bool success;
  final String message;
  final String? fileUrl;
  final String? fileId;
  final int? statusCode;
  final Map<String, dynamic>? rawData;

  UploadResponse({
    required this.success,
    required this.message,
    this.fileUrl,
    this.fileId,
    this.statusCode,
    this.rawData,
  });

  factory UploadResponse.fromJson(Map<String, dynamic> json) {
    return UploadResponse(
      success: json['success'] == true || json['id'] != null,
      message: json['message'] as String? ?? 'Upload completed',
      fileUrl: json['fileUrl'] as String? ?? json['url'] as String?,
      fileId: json['id']?.toString(),
      rawData: json,
    );
  }

  factory UploadResponse.error(String message, {int? statusCode}) {
    return UploadResponse(
      success: false,
      message: message,
      statusCode: statusCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'message': message,
    'fileUrl': fileUrl,
    'fileId': fileId,
  };
}
