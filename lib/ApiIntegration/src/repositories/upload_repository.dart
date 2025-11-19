import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;
import '../core/cloudinary_config.dart';
import '../models/file_model.dart';
import '../models/upload_response.dart';

class UploadRepository {
  // Note: We create separate Dio instances for Cloudinary API calls
  // The dio parameter is not used but kept for compatibility
  UploadRepository(Dio dio);

  /// GET: Fetch all uploaded files/images from Cloudinary
  /// Note: Cloudinary Admin API requires authentication with API secret
  Future<List<FileModel>> getAllFiles() async {
    try {
      // Cloudinary Admin API endpoint for listing resources
      // Use Basic Authentication (api_key:api_secret as base64)
      final url = '${CloudinaryConfig.baseUrl}/${CloudinaryConfig.cloudName}/resources/image';
      
      // Create Basic Auth credentials
      final credentials = '${CloudinaryConfig.apiKey}:${CloudinaryConfig.apiSecret}';
      final basicAuth = base64Encode(utf8.encode(credentials));
      
      print('🔐 Using Basic Auth for Admin API');
      
      // Use Cloudinary Admin API endpoint directly
      final cloudinaryDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Authorization': 'Basic $basicAuth',
          },
        ),
      );
      
      final response = await cloudinaryDio.get(
        url,
        queryParameters: {
          'max_results': 500,
          'type': 'upload',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final resources = data['resources'] as List? ?? [];
        
        print('📥 Fetched ${resources.length} files from Cloudinary');
        
        // Filter out Cloudinary sample files (they have 'samples' in public_id)
        // and only return user-uploaded files
        final userFiles = <Map<String, dynamic>>[];
        for (final e in resources) {
          final resource = e as Map<String, dynamic>;
          final publicId = resource['public_id'] as String? ?? '';
          final type = resource['type'] as String?;
          
          // Debug each file
          print('🔍 Checking file: public_id=$publicId, type=$type, original_filename=${resource['original_filename']}');
          
          // Exclude sample files - only show files that don't contain 'samples' in public_id
          // and are of type 'upload'
          if (!publicId.contains('samples/') && type == 'upload') {
            userFiles.add(resource);
            print('✅ Included: $publicId');
          } else {
            print('❌ Excluded: $publicId (samples=${publicId.contains('samples/')}, type=$type)');
          }
        }
        
        print('📥 Filtered to ${userFiles.length} user-uploaded files out of ${resources.length} total');
        
        return userFiles.map((e) {
          final resource = e;
          
          // Parse description from context
          // Cloudinary stores context as: context: { description: "value" }
          // or context: { custom: { description: "value" } }
          String? description;
          if (resource['context'] != null) {
            final context = resource['context'] as Map<String, dynamic>?;
            if (context != null) {
              // Try direct description field first
              description = context['description'] as String?;
              // If not found, try custom.description
              if (description == null && context['custom'] != null) {
                final custom = context['custom'] as Map<String, dynamic>?;
                description = custom?['description'] as String?;
              }
            }
          }
          
          // Use original_filename if available, otherwise use public_id
          final fileName = resource['original_filename'] as String? ?? 
                          (resource['public_id'] as String? ?? 'image').split('/').last;
          
          final fileModel = FileModel(
            id: resource['public_id'] as String? ?? '',
            fileName: fileName,
            fileUrl: resource['secure_url'] as String? ?? resource['url'] as String? ?? '',
            description: description,
            uploadedAt: resource['created_at'] != null
                ? DateTime.parse(resource['created_at'] as String)
                : DateTime.now(),
            status: 'completed',
            fileSize: resource['bytes'] as int?,
            contentType: resource['format'] != null ? 'image/${resource['format']}' : null,
          );
          
          print('📄 File: ${fileModel.fileName}, Description: ${fileModel.description ?? "none"}');
          
          return fileModel;
        }).toList();
      }
      
      print('⚠️ No resources found in response or invalid status code');
      return [];
    } on DioException catch (e) {
      print('❌ Error fetching files: ${e.type}');
      print('❌ Error message: ${e.message}');
      print('❌ Response status: ${e.response?.statusCode}');
      print('❌ Response data: ${e.response?.data}');
      // Return empty list instead of throwing for better UX
      return [];
    } catch (e, stackTrace) {
      print('❌ Unexpected error fetching files: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  /// GET: Fetch single file by public_id from Cloudinary
  Future<FileModel?> getFileById(String publicId) async {
    try {
      // Cloudinary Admin API endpoint for single resource
      // Use Basic Authentication (api_key:api_secret as base64)
      final url = '${CloudinaryConfig.baseUrl}/${CloudinaryConfig.cloudName}/resources/image/upload/$publicId';
      
      // Create Basic Auth credentials
      final credentials = '${CloudinaryConfig.apiKey}:${CloudinaryConfig.apiSecret}';
      final basicAuth = base64Encode(utf8.encode(credentials));
      
      // Use Cloudinary Admin API endpoint directly
      final cloudinaryDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Authorization': 'Basic $basicAuth',
          },
        ),
      );
      
      final response = await cloudinaryDio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final resource = response.data as Map<String, dynamic>;
        
        // Parse description from context (same logic as getAllFiles)
        String? description;
        if (resource['context'] != null) {
          final context = resource['context'] as Map<String, dynamic>?;
          if (context != null) {
            description = context['description'] as String?;
            if (description == null && context['custom'] != null) {
              final custom = context['custom'] as Map<String, dynamic>?;
              description = custom?['description'] as String?;
            }
          }
        }
        
        return FileModel(
          id: resource['public_id'] as String? ?? publicId,
          fileName: (resource['public_id'] as String? ?? publicId).split('/').last,
          fileUrl: resource['secure_url'] as String? ?? resource['url'] as String? ?? '',
          description: description,
          uploadedAt: resource['created_at'] != null
              ? DateTime.parse(resource['created_at'] as String)
              : DateTime.now(),
          status: 'completed',
          fileSize: resource['bytes'] as int?,
          contentType: resource['format'] != null ? 'image/${resource['format']}' : null,
        );
      }
      return null;
    } on DioException catch (e) {
      print('❌ Error fetching file: $e');
      return null;
    }
  }

  /// POST: Upload a file/image to Cloudinary (multipart/form-data)
  /// Uses signed upload with API key and signature for security
  Future<UploadResponse> uploadFile({
    required File file,
    required String description,
    required void Function(int sentBytes, int totalBytes) onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final fileName = path.basename(file.path);
      
      // Use unsigned upload with preset (no signature or api_key needed)
      // This is more secure for client-side apps
      final formDataMap = <String, dynamic>{
        'upload_preset': CloudinaryConfig.uploadPreset,
      };
      
      // Add context if description is provided
      if (description.isNotEmpty) {
        formDataMap['context'] = 'description=$description';
      }
      
      print('📤 Using unsigned upload with preset: ${CloudinaryConfig.uploadPreset}');
      
      // Add file to form data
      final fileSize = await file.length();
      print('📤 Preparing upload to Cloudinary');
      print('📤 Endpoint: ${CloudinaryConfig.uploadEndpoint}');
      print('📤 File: $fileName (${fileSize} bytes)');
      print('📤 Description: $description');

      final formData = FormData.fromMap({
        ...formDataMap,
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });

      // Use Cloudinary upload endpoint directly (create new Dio instance for full URL)
      // Cloudinary uses a different base URL than our default API
      final cloudinaryDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      print('📤 Starting upload request...');
      final response = await cloudinaryDio.post(
        CloudinaryConfig.uploadEndpoint,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
        ),
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );

      print('✅ Cloudinary response status: ${response.statusCode}');
      print('✅ Cloudinary response: ${response.data}');

      if (response.statusCode == 200 && response.data != null) {
        final cloudinaryResponse = response.data as Map<String, dynamic>;
        
        // Check if upload was successful
        if (cloudinaryResponse['public_id'] != null) {
          return UploadResponse(
            success: true,
            message: 'Upload completed successfully',
            fileUrl: cloudinaryResponse['secure_url'] as String? ?? 
                     cloudinaryResponse['url'] as String? ?? '',
            fileId: cloudinaryResponse['public_id'] as String?,
            statusCode: response.statusCode,
            rawData: cloudinaryResponse,
          );
        } else {
          return UploadResponse.error(
            cloudinaryResponse['error']?['message'] as String? ?? 'Upload failed: Invalid response',
            statusCode: response.statusCode,
          );
        }
      }

      return UploadResponse.error(
        'Upload failed: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      print('❌ DioException during upload: ${e.type}');
      print('❌ Error message: ${e.message}');
      print('❌ Response status: ${e.response?.statusCode}');
      print('❌ Response data: ${e.response?.data}');
      print('❌ Request path: ${e.requestOptions.path}');
      
      if (CancelToken.isCancel(e)) {
        print('⚠️ Upload cancelled by user');
        return UploadResponse.error('Upload cancelled by user');
      }
      
      // Parse Cloudinary error response
      String errorMessage = 'Upload failed';
      if (e.response?.data != null) {
        try {
          final errorData = e.response!.data as Map<String, dynamic>?;
          errorMessage = errorData?['error']?['message'] as String? ?? 
                        e.message ?? 'Upload failed';
          print('📋 Parsed error message: $errorMessage');
        } catch (parseError) {
          print('⚠️ Error parsing response: $parseError');
          errorMessage = e.message ?? 'Upload failed: ${e.response?.statusCode}';
        }
      } else {
        errorMessage = e.message ?? 'Upload failed: Network error';
      }
      
      return UploadResponse.error(
        errorMessage,
        statusCode: e.response?.statusCode,
      );
    } catch (e, stackTrace) {
      print('❌ Unexpected error during upload: $e');
      print('❌ Stack trace: $stackTrace');
      return UploadResponse.error(
        'Unexpected error: $e',
      );
    }
  }

  /// PUT: Update file metadata or re-upload to Cloudinary
  /// Note: Cloudinary doesn't support PUT for updates. We'll upload with the same public_id
  Future<UploadResponse> updateFile({
    required String fileId,
    required String description,
    File? newFile,
    required void Function(int sentBytes, int totalBytes) onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      if (newFile == null) {
        // Only update metadata (context) - use Admin API with Basic Auth
        // Cloudinary Admin API endpoint for updating context
        final url = '${CloudinaryConfig.baseUrl}/${CloudinaryConfig.cloudName}/resources/image/upload/$fileId';
        
        // Create Basic Auth credentials
        final credentials = '${CloudinaryConfig.apiKey}:${CloudinaryConfig.apiSecret}';
        final basicAuth = base64Encode(utf8.encode(credentials));
        
        print('📝 Updating context for file: $fileId');
        print('📝 New description: $description');
        
        final cloudinaryDio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            headers: {
              'Authorization': 'Basic $basicAuth',
            },
          ),
        );
        
        // Update context using Admin API
        // Format: context=key=value|key2=value2
        final contextValue = description.isNotEmpty ? 'description=$description' : '';
        
        final response = await cloudinaryDio.post(
          url,
          queryParameters: {
            if (contextValue.isNotEmpty) 'context': contextValue,
          },
        );
        
        print('📝 Update context response: ${response.statusCode}');
        print('📝 Update context data: ${response.data}');
        
        if (response.statusCode == 200) {
          return UploadResponse(
            success: true,
            message: 'File description updated successfully',
            fileId: fileId,
            statusCode: response.statusCode,
          );
        }
        
        return UploadResponse.error(
          'Failed to update description: ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }

      // Re-upload with same public_id (overwrites existing)
      // Use unsigned upload with preset
      final fileName = path.basename(newFile.path);
      
      final formDataMap = <String, dynamic>{
        'upload_preset': CloudinaryConfig.uploadPreset,
        'public_id': fileId, // Use existing public_id to overwrite
        'overwrite': 'true',
      };
      
      if (description.isNotEmpty) {
        formDataMap['context'] = 'description=$description';
      }
      
      print('📤 Using unsigned upload with preset for update: ${CloudinaryConfig.uploadPreset}');

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(newFile.path, filename: fileName),
        ...formDataMap,
      });

      // Use Cloudinary upload endpoint directly
      final cloudinaryDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      print('📤 Starting update upload request...');
      final response = await cloudinaryDio.post(
        CloudinaryConfig.uploadEndpoint,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
        ),
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );

      print('✅ Update response status: ${response.statusCode}');
      print('✅ Update response: ${response.data}');

      if (response.statusCode == 200 && response.data != null) {
        final cloudinaryResponse = response.data as Map<String, dynamic>;
        if (cloudinaryResponse['public_id'] != null) {
          return UploadResponse(
            success: true,
            message: 'File updated successfully',
            fileUrl: cloudinaryResponse['secure_url'] as String? ?? 
                     cloudinaryResponse['url'] as String? ?? '',
            fileId: cloudinaryResponse['public_id'] as String?,
            statusCode: response.statusCode,
            rawData: cloudinaryResponse,
          );
        } else {
          return UploadResponse.error(
            cloudinaryResponse['error']?['message'] as String? ?? 'Update failed: Invalid response',
            statusCode: response.statusCode,
          );
        }
      }

      return UploadResponse.error(
        'Update failed: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return UploadResponse.error('Update cancelled by user');
      }
      return UploadResponse.error(
        e.response?.data?['error']?['message'] as String? ?? 
        e.message ?? 'Update failed',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// DELETE: Delete a file by public_id from Cloudinary
  /// Note: Cloudinary Admin API requires authentication, so this may need backend support
  Future<bool> deleteFile(String publicId) async {
    try {
      // Cloudinary Admin API endpoint for deletion
      // Use Basic Authentication (api_key:api_secret as base64)
      final url = '${CloudinaryConfig.baseUrl}/${CloudinaryConfig.cloudName}/resources/image/upload';
      
      // Create Basic Auth credentials
      final credentials = '${CloudinaryConfig.apiKey}:${CloudinaryConfig.apiSecret}';
      final basicAuth = base64Encode(utf8.encode(credentials));
      
      // Use Cloudinary Admin API endpoint directly
      final cloudinaryDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Authorization': 'Basic $basicAuth',
          },
        ),
      );
      
      print('🗑️ Deleting file: $publicId');
      
      final response = await cloudinaryDio.delete(
        url,
        queryParameters: {
          'public_id': publicId,
        },
      );

      print('🗑️ Delete response status: ${response.statusCode}');
      print('🗑️ Delete response: ${response.data}');

      return response.statusCode == 200 || response.statusCode == 204;
    } on DioException catch (e) {
      print('❌ Error deleting file: $e');
      // Return false instead of throwing for better UX
      return false;
    }
  }

}
