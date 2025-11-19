import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/file_model.dart';
import '../models/upload_response.dart';
import '../repositories/upload_repository.dart';

// ============================================================================
// PROVIDERS
// ============================================================================

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  // Create a dummy Dio instance (not used, we create separate instances for Cloudinary)
  return UploadRepository(Dio());
});

// GET all files
final filesListProvider = FutureProvider<List<FileModel>>((ref) async {
  final repo = ref.watch(uploadRepositoryProvider);
  return repo.getAllFiles();
});

// GET single file by ID
final fileDetailProvider = FutureProvider.family<FileModel?, String>((
  ref,
  fileId,
) async {
  final repo = ref.watch(uploadRepositoryProvider);
  return repo.getFileById(fileId);
});

// ============================================================================
// STATE CLASSES
// ============================================================================

class UploadState {
  final double progress; // 0.0 - 1.0
  final bool isLoading;
  final bool isUploading; // True when file is being uploaded
  final UploadResponse? response;
  final String? error;
  final CancelToken? cancelToken;
  final String? uploadingFileName;

  UploadState({
    this.progress = 0.0,
    this.isLoading = false,
    this.isUploading = false,
    this.response,
    this.error,
    this.cancelToken,
    this.uploadingFileName,
  });

  UploadState copyWith({
    double? progress,
    bool? isLoading,
    bool? isUploading,
    UploadResponse? response,
    String? error,
    CancelToken? cancelToken,
    String? uploadingFileName,
  }) {
    return UploadState(
      progress: progress ?? this.progress,
      isLoading: isLoading ?? this.isLoading,
      isUploading: isUploading ?? this.isUploading,
      response: response ?? this.response,
      error: error ?? this.error,
      cancelToken: cancelToken ?? this.cancelToken,
      uploadingFileName: uploadingFileName ?? this.uploadingFileName,
    );
  }

  void reset() {
    // Helper method
  }
}

class UpdateUploadState {
  final double progress;
  final bool isLoading;
  final bool isUpdating;
  final UploadResponse? response;
  final String? error;
  final CancelToken? cancelToken;
  final String? updatingFileId;

  UpdateUploadState({
    this.progress = 0.0,
    this.isLoading = false,
    this.isUpdating = false,
    this.response,
    this.error,
    this.cancelToken,
    this.updatingFileId,
  });

  UpdateUploadState copyWith({
    double? progress,
    bool? isLoading,
    bool? isUpdating,
    UploadResponse? response,
    String? error,
    CancelToken? cancelToken,
    String? updatingFileId,
  }) {
    return UpdateUploadState(
      progress: progress ?? this.progress,
      isLoading: isLoading ?? this.isLoading,
      isUpdating: isUpdating ?? this.isUpdating,
      response: response ?? this.response,
      error: error ?? this.error,
      cancelToken: cancelToken ?? this.cancelToken,
      updatingFileId: updatingFileId ?? this.updatingFileId,
    );
  }
}

class DeleteState {
  final bool isDeleting;
  final String? deletingFileId;
  final String? error;
  final bool deleteSuccess;

  DeleteState({
    this.isDeleting = false,
    this.deletingFileId,
    this.error,
    this.deleteSuccess = false,
  });

  DeleteState copyWith({
    bool? isDeleting,
    String? deletingFileId,
    String? error,
    bool? deleteSuccess,
  }) {
    return DeleteState(
      isDeleting: isDeleting ?? this.isDeleting,
      deletingFileId: deletingFileId ?? this.deletingFileId,
      error: error ?? this.error,
      deleteSuccess: deleteSuccess ?? this.deleteSuccess,
    );
  }
}

// ============================================================================
// UPLOAD NOTIFIER (POST + GET)
// ============================================================================

class UploadNotifier extends StateNotifier<UploadState> {
  final UploadRepository _repo;
  final Ref _ref;

  UploadNotifier(this._repo, this._ref) : super(UploadState());

  Future<void> uploadImage(File image, String description) async {
    final cancelToken = CancelToken();
    final fileName = image.path.split('/').last;

    state = state.copyWith(
      isLoading: true,
      isUploading: true,
      progress: 0.0,
      cancelToken: cancelToken,
      uploadingFileName: fileName,
      error: null,
      response: null,
    );

    try {
      final response = await _repo.uploadFile(
        file: image,
        description: description,
        onSendProgress: (sent, total) {
          final progress = total > 0 ? sent / total : 0.0;
          state = state.copyWith(progress: progress);
        },
        cancelToken: cancelToken,
      );

      if (response.success) {
        state = state.copyWith(
          isLoading: false,
          isUploading: false,
          response: response,
          progress: 1.0,
          error: null,
        );
        // Refresh file list after successful upload
        // Wait a moment for Cloudinary to process the upload
        await Future.delayed(const Duration(milliseconds: 500));
        print('🔄 Refreshing files list after successful upload...');
        _ref.refresh(filesListProvider);
      } else {
        state = state.copyWith(
          isLoading: false,
          isUploading: false,
          error: response.message,
          response: response,
        );
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        state = state.copyWith(
          isLoading: false,
          isUploading: false,
          error: 'Upload cancelled by user',
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          isUploading: false,
          error: e.message ?? 'Upload failed',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isUploading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> cancelUpload() async {
    state.cancelToken?.cancel('User cancelled upload');
    state = state.copyWith(
      isLoading: false,
      isUploading: false,
      cancelToken: null,
    );
  }

  void resetUploadState() {
    state = UploadState();
  }
}

final uploadNotifierProvider =
    StateNotifierProvider<UploadNotifier, UploadState>((ref) {
      final repo = ref.watch(uploadRepositoryProvider);
      return UploadNotifier(repo, ref);
    });

// ============================================================================
// UPDATE NOTIFIER (PUT)
// ============================================================================

class UpdateUploadNotifier extends StateNotifier<UpdateUploadState> {
  final UploadRepository _repo;
  final Ref _ref;

  UpdateUploadNotifier(this._repo, this._ref) : super(UpdateUploadState());

  Future<void> updateFile({
    required String fileId,
    required String description,
    File? newFile,
  }) async {
    final cancelToken = CancelToken();

    state = state.copyWith(
      isLoading: true,
      isUpdating: true,
      progress: 0.0,
      cancelToken: cancelToken,
      updatingFileId: fileId,
      error: null,
      response: null,
    );

    try {
      final response = await _repo.updateFile(
        fileId: fileId,
        description: description,
        newFile: newFile,
        onSendProgress: (sent, total) {
          final progress = total > 0 ? sent / total : 0.0;
          state = state.copyWith(progress: progress);
        },
        cancelToken: cancelToken,
      );

      if (response.success) {
        state = state.copyWith(
          isLoading: false,
          isUpdating: false,
          response: response,
          progress: 1.0,
          error: null,
        );
        // Refresh file list and details after successful update
        _ref.refresh(filesListProvider);
        _ref.refresh(fileDetailProvider(fileId));
      } else {
        state = state.copyWith(
          isLoading: false,
          isUpdating: false,
          error: response.message,
          response: response,
        );
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        state = state.copyWith(
          isLoading: false,
          isUpdating: false,
          error: 'Update cancelled by user',
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          isUpdating: false,
          error: e.message ?? 'Update failed',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isUpdating: false,
        error: e.toString(),
      );
    }
  }

  Future<void> cancelUpdate() async {
    state.cancelToken?.cancel('User cancelled update');
    state = state.copyWith(
      isLoading: false,
      isUpdating: false,
      cancelToken: null,
    );
  }

  void resetUpdateState() {
    state = UpdateUploadState();
  }
}

final updateUploadNotifierProvider =
    StateNotifierProvider<UpdateUploadNotifier, UpdateUploadState>((ref) {
      final repo = ref.watch(uploadRepositoryProvider);
      return UpdateUploadNotifier(repo, ref);
    });

// ============================================================================
// DELETE NOTIFIER (DELETE)
// ============================================================================

class DeleteNotifier extends StateNotifier<DeleteState> {
  final UploadRepository _repo;
  final Ref _ref;

  DeleteNotifier(this._repo, this._ref) : super(DeleteState());

  Future<void> deleteFile(String fileId) async {
    state = state.copyWith(
      isDeleting: true,
      deletingFileId: fileId,
      error: null,
      deleteSuccess: false,
    );

    try {
      final success = await _repo.deleteFile(fileId);

      if (success) {
        state = state.copyWith(
          isDeleting: false,
          deleteSuccess: true,
          error: null,
        );
        // Refresh file list after successful deletion
        _ref.refresh(filesListProvider);

        // Reset state after 2 seconds
        await Future.delayed(const Duration(seconds: 2));
        state = state.copyWith(deleteSuccess: false);
      } else {
        state = state.copyWith(
          isDeleting: false,
          error: 'Failed to delete file',
          deleteSuccess: false,
        );
      }
    } on DioException catch (e) {
      state = state.copyWith(
        isDeleting: false,
        error: e.message ?? 'Delete failed',
        deleteSuccess: false,
      );
    } catch (e) {
      state = state.copyWith(
        isDeleting: false,
        error: e.toString(),
        deleteSuccess: false,
      );
    }
  }

  void resetDeleteState() {
    state = DeleteState();
  }
}

final deleteNotifierProvider =
    StateNotifierProvider<DeleteNotifier, DeleteState>((ref) {
      final repo = ref.watch(uploadRepositoryProvider);
      return DeleteNotifier(repo, ref);
    });
