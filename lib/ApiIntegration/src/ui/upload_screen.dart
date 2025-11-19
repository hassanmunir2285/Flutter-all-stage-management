import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/models/file_model.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/providers/upload_provider.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/ui/widgets/file_list_widget.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/ui/widgets/upload_progress_widget.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/ui/widgets/upload_success_widget.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _descriptionController = TextEditingController();
  File? _selectedFile;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFile = File(result.files.first.path!);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
      }
    }
  }

  Future<void> _handleUpload(WidgetRef ref) async {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a file first')),
      );
      return;
    }

    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }

    final uploadNotifier = ref.read(uploadNotifierProvider.notifier);
    await uploadNotifier.uploadImage(
      _selectedFile!,
      _descriptionController.text.trim(),
    );

    // Get the updated state after upload
    final updatedState = ref.read(uploadNotifierProvider);
    
    // Clear form
    _descriptionController.clear();
    setState(() {
      _selectedFile = null;
    });
    
    // Switch to Files tab after successful upload
    if (updatedState.response?.success == true) {
      // Wait a moment for the list to refresh, then switch tabs
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) {
        _tabController.animateTo(1);
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File uploaded successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uploadState = ref.watch(uploadNotifierProvider);
    final filesList = ref.watch(filesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('📁 File Upload Manager'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.cloud_upload), text: 'Upload'),
            Tab(icon: Icon(Icons.list), text: 'Files'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // UPLOAD TAB
          _buildUploadTab(context, ref, uploadState),

          // FILES LIST TAB
          _buildFilesListTab(context, filesList),
        ],
      ),
    );
  }

  Widget _buildUploadTab(
    BuildContext context,
    WidgetRef ref,
    UploadState uploadState,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // File/Image preview
          if (_selectedFile != null)
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedFile!.path.split('/').last,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_selectedFile!.lengthSync() / 1024 / 1024).toStringAsFixed(2)} MB',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              elevation: 1,
              color: Colors.grey[100],
              child: const Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.image, size: 64, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('No file selected'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),

          // File pickers
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  onPressed: uploadState.isUploading
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                  onPressed: uploadState.isUploading
                      ? null
                      : () => _pickImage(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.folder),
                  label: const Text('File'),
                  onPressed: uploadState.isUploading ? null : _pickFile,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description input
          TextField(
            controller: _descriptionController,
            enabled: !uploadState.isUploading,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Enter file description (optional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Upload/Cancel buttons
          if (!uploadState.isUploading)
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload File'),
              onPressed: _selectedFile == null
                  ? null
                  : () => _handleUpload(ref),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            )
          else
            Column(
              children: [
                UploadProgressWidget(state: uploadState),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.cancel),
                  label: const Text('Cancel Upload'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () {
                    ref.read(uploadNotifierProvider.notifier).cancelUpload();
                  },
                ),
              ],
            ),
          const SizedBox(height: 16),

          // Success message
          if (uploadState.response != null && uploadState.response!.success)
            UploadSuccessWidget(response: uploadState.response!),

          // Error message
          if (uploadState.error != null)
            Card(
              color: Colors.red[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        uploadState.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilesListTab(
    BuildContext context,
    AsyncValue<List<FileModel>> filesList,
  ) {
    return filesList.when(
      loading: () => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading files...'),
          ],
        ),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Error: $error',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: () => ref.refresh(filesListProvider),
            ),
          ],
        ),
      ),
      data: (files) {
        if (files.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text(
                  'No files uploaded yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Upload your first file to get started!',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Upload a file'),
                  onPressed: () {
                    _tabController.animateTo(0);
                  },
                ),
              ],
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${files.length} file${files.length == 1 ? '' : 's'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh',
                    onPressed: () => ref.refresh(filesListProvider),
                  ),
                ],
              ),
            ),
            Expanded(child: FileListWidget(files: files)),
          ],
        );
      },
    );
  }
}
