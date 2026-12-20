import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_error.dart';
import 'common.dart';

class PrivateImage extends StatefulWidget {
  const PrivateImage({super.key, required this.bucket, required this.path, this.fit = BoxFit.cover});
  final String bucket;
  final String? path;
  final BoxFit fit;
  @override
  State<PrivateImage> createState() => _PrivateImageState();
}

class _PrivateImageState extends State<PrivateImage> {
  Future<String>? _url;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void didUpdateWidget(covariant PrivateImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.bucket != widget.bucket) _load();
  }
  void _load() {
    final path = widget.path;
    _url = path == null || path.isEmpty ? null : Get.find<StorageService>().signedUrl(widget.bucket, path);
  }
  Widget placeholder({bool retry = false}) => ColoredBox(color: AppColors.pale, child: Center(
    child: retry ? IconButton(tooltip: 'Retry loading image', icon: const Icon(Icons.refresh, color: AppColors.primary),
      onPressed: () => setState(_load)) : const Icon(Icons.image_outlined, color: AppColors.primary, size: 29)));
  @override
  Widget build(BuildContext context) {
    if (_url == null) return placeholder();
    return FutureBuilder<String>(future: _url, builder: (context, snapshot) {
      if (snapshot.hasError) return placeholder(retry: true);
      if (!snapshot.hasData) return const ColoredBox(color: AppColors.pale,
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))));
      return Image.network(snapshot.data!, fit: widget.fit, width: double.infinity, height: double.infinity,
        errorBuilder: (context, error, stackTrace) => placeholder(retry: true));
    });
  }
}

class PhotoField extends StatefulWidget {
  const PhotoField({super.key, required this.onChanged, this.photo, this.existingPath, required this.bucket, this.enabled = true});
  final PickedPhoto? photo;
  final String? existingPath;
  final String bucket;
  final ValueChanged<PickedPhoto> onChanged;
  final bool enabled;
  @override
  State<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends State<PhotoField> {
  bool picking = false;
  Future<void> choose() async {
    final source = await showModalBottomSheet<ImageSource>(context: context, builder: (context) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.camera_alt_outlined), title: const Text('Take a photo'),
          onTap: () => Navigator.pop(context, ImageSource.camera)),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(context, ImageSource.gallery)),
      ]),
    ));
    if (source == null || !mounted) return;
    setState(() => picking = true);
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      if (file != null) {
        final photo = await PickedPhoto.fromFile(file);
        if (mounted) widget.onChanged(photo);
      }
    } catch (error) {
      if (mounted) notifyUser(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final hasImage = widget.photo != null || (widget.existingPath?.isNotEmpty ?? false);
    final preview = ClipRRect(borderRadius: BorderRadius.circular(13), child: SizedBox(height: 136,
      child: widget.photo != null
        ? Image.memory(widget.photo!.bytes, fit: BoxFit.cover)
        : PrivateImage(bucket: widget.bucket, path: widget.existingPath),
    ));
    final upload = Material(
      color: AppColors.pale,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: picking || !widget.enabled ? null : choose,
        child: SizedBox(height: 136, child: Center(child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.add_a_photo_outlined, size: 29, color: AppColors.dark),
            const SizedBox(height: 8),
            Text(picking ? 'Opening…' : hasImage ? 'Change Photo' : 'Upload Photo',
              textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (!hasImage) ...[
              const SizedBox(height: 5),
              const Text('JPEG, PNG, WebP · Max 5 MB', textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
          ]),
        ))),
      ),
    );
    if (!hasImage) return upload;
    return Row(children: [Expanded(child: preview), const SizedBox(width: 12), Expanded(child: upload)]);
  }
}
