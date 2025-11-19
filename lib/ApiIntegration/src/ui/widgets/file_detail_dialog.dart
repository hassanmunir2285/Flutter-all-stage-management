import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/file_model.dart';
import '../../providers/upload_provider.dart';

class FileDetailDialog extends StatelessWidget {
  final FileModel file;

  const FileDetailDialog({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image preview
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: Image.network(
                file.fileUrl,
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 250,
                    color: Colors.grey[200],
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Failed to load image'),
                      ],
                    ),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    height: 250,
                    color: Colors.grey[200],
                    child: Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
            // Details
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.fileName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow('Size:', file.fileSizeDisplay),
                  _DetailRow('Uploaded:', file.formattedDate),
                  _DetailRow('Status:', file.status),
                  if (file.description != null && file.description!.isNotEmpty)
                    _DetailRow('Description:', file.description!),
                  if (file.contentType != null)
                    _DetailRow('Content Type:', file.contentType!),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text(
                    'URL:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    file.fileUrl,
                    style: const TextStyle(fontSize: 11, color: Colors.blue),
                  ),
                ],
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value, overflow: TextOverflow.ellipsis, maxLines: 2),
          ),
        ],
      ),
    );
  }
}

class EditFileDialog extends ConsumerStatefulWidget {
  final FileModel file;

  const EditFileDialog({super.key, required this.file});

  @override
  ConsumerState<EditFileDialog> createState() => _EditFileDialogState();
}

class _EditFileDialogState extends ConsumerState<EditFileDialog> {
  late TextEditingController _descriptionController;
  File? _newFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: widget.file.description ?? '',
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickNewFile() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        _newFile = File(picked.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final updateState = ref.watch(updateUploadNotifierProvider);
    final isUpdating =
        updateState.updatingFileId == widget.file.id && updateState.isUpdating;

    return AlertDialog(
      title: const Text('Edit File'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _descriptionController,
              enabled: !isUpdating,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_newFile != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _newFile!.path.split('/').last,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_library),
                label: const Text('Select New File (Optional)'),
                onPressed: isUpdating ? null : _pickNewFile,
              ),
            if (isUpdating) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: updateState.progress),
              const SizedBox(height: 8),
              Text(
                '${(updateState.progress * 100).toStringAsFixed(0)}%',
                textAlign: TextAlign.center,
              ),
            ],
            if (updateState.error != null &&
                updateState.updatingFileId == widget.file.id)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  updateState.error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isUpdating ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isUpdating
              ? null
              : () async {
                  await ref
                      .read(updateUploadNotifierProvider.notifier)
                      .updateFile(
                        fileId: widget.file.id,
                        description: _descriptionController.text,
                        newFile: _newFile,
                      );
                  if (mounted) {
                    final updateState = ref.read(updateUploadNotifierProvider);
                    if (updateState.response?.success == true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('File updated successfully'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    } else if (updateState.error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: ${updateState.error}'),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                    Navigator.pop(context);
                  }
                },
          child: const Text('Update'),
        ),
      ],
    );
  }
}
