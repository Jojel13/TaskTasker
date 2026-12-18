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

  /// Impede path traversal (`../`, `/`, `\`, caracteres nulos ou drive letter Windows).
  static bool isSafeFileName(String fileName) {
    final trimmed = fileName.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed == '.' || trimmed == '..') return false;
    if (trimmed.contains('/') || trimmed.contains('\\') || trimmed.contains('\u0000')) {
      return false;
    }
    if (trimmed.contains('..') || trimmed.contains(':')) return false;
    return true;
  }

  static Future<Directory> ensureImagesDir() async {
    final dir = await supportDirProvider();
    final imagesDir = Directory('${dir.path}/task_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    return imagesDir;
  }

  static Future<Directory> _ensureImagesDir() => ensureImagesDir();

  static Future<bool> isValidStoredImage(String fileName) async {
    if (!isSafeFileName(fileName)) return false;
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
    if (!isSafeFileName(fileName)) return null;
    final imagesDir = await _ensureImagesDir();
    final file = File('${imagesDir.path}/$fileName');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  static Future<void> deleteImage(String fileName) async {
    if (!isSafeFileName(fileName)) return;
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
    if (!isSafeFileName(sourceFileName)) return null;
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

  /// Lista todos os arquivos de imagem regulares (ignora `.tmp` e nomes inseguros).
  static Future<Map<String, Uint8List>> readAllStoredImages(Iterable<String> fileNames) async {
    final imagesDir = await _ensureImagesDir();
    final result = <String, Uint8List>{};
    for (final name in fileNames.toSet()) {
      if (!isSafeFileName(name)) continue;
      final file = File('${imagesDir.path}/$name');
      if (await file.exists() && await file.length() > 0) {
        result[name] = await file.readAsBytes();
      }
    }
    return result;
  }
}
