import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

class ImageService {
  static final ImagePicker _picker = ImagePicker();

  /// Hooks injetáveis para testes isolados (sem tocar diretórios reais ou câmera nativa).
  static Future<Directory> Function() supportDirProvider = getApplicationSupportDirectory;
  static Future<XFile?> Function({required bool fromCamera})? pickOverride;
  static Future<File?> Function(String sourcePath, String targetPath)? compressOverride;

  static Future<Directory> _ensureImagesDir() async {
    final dir = await supportDirProvider();
    final imagesDir = Directory('${dir.path}/task_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    return imagesDir;
  }

  static Future<bool> isValidStoredImage(String fileName) async {
    if (fileName.trim().isEmpty) return false;
    final imagesDir = await _ensureImagesDir();
    final file = File('${imagesDir.path}/$fileName');
    if (!await file.exists()) return false;
    return (await file.length()) > 0;
  }

  static Future<String?> pickAndSaveImage(String taskId, {bool fromCamera = false}) async {
    File? tempTargetFile;
    try {
      final XFile? pickedFile = pickOverride != null
          ? await pickOverride!(fromCamera: fromCamera)
          : await _picker.pickImage(
              source: fromCamera ? ImageSource.camera : ImageSource.gallery,
              imageQuality: 80,
            );

      if (pickedFile == null) return null;

      final imagesDir = await _ensureImagesDir();
      final ts = DateTime.now().microsecondsSinceEpoch;
      final String fileName = 'img_${taskId}_$ts.jpg';
      final String tempPath = '${imagesDir.path}/.$fileName.tmp';
      final String finalPath = '${imagesDir.path}/$fileName';
      tempTargetFile = File(tempPath);

      if (compressOverride != null) {
        final out = await compressOverride!(pickedFile.path, tempPath);
        if (out == null) {
          if (await tempTargetFile.exists()) await tempTargetFile.delete();
          return null;
        }
      } else {
        final result = await FlutterImageCompress.compressAndGetFile(
          pickedFile.path,
          tempPath,
          quality: 75,
          minWidth: 800,
          minHeight: 800,
        );
        if (result == null) {
          if (await tempTargetFile.exists()) await tempTargetFile.delete();
          return null;
        }
      }

      // Valida arquivo gerado antes de promover para o nome definitivo
      if (!await tempTargetFile.exists() || await tempTargetFile.length() == 0) {
        if (await tempTargetFile.exists()) await tempTargetFile.delete();
        return null;
      }

      await tempTargetFile.rename(finalPath);
      tempTargetFile = null;
      return fileName;
    } catch (e) {
      debugPrint('Erro ao salvar imagem: $e');
      if (tempTargetFile != null) {
        try {
          if (await tempTargetFile.exists()) await tempTargetFile.delete();
        } catch (_) {}
      }
      return null;
    }
  }

  static Future<File?> getImageFile(String fileName) async {
    final imagesDir = await _ensureImagesDir();
    final file = File('${imagesDir.path}/$fileName');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  static Future<void> deleteImage(String fileName) async {
    try {
      final imagesDir = await _ensureImagesDir();
      final file = File('${imagesDir.path}/$fileName');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Erro ao deletar imagem: $e');
    }
  }

  static Future<String?> copyImage(String sourceFileName) async {
    try {
      final imagesDir = await _ensureImagesDir();
      final sourceFile = File('${imagesDir.path}/$sourceFileName');

      if (!await sourceFile.exists() || await sourceFile.length() == 0) return null;

      final newFileName = 'img_copy_${DateTime.now().microsecondsSinceEpoch}_${sourceFileName.hashCode}.jpg';
      final targetPath = '${imagesDir.path}/$newFileName';

      await sourceFile.copy(targetPath);
      return newFileName;
    } catch (e) {
      debugPrint('Erro ao copiar imagem: $e');
      return null;
    }
  }
}
