import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/image_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv env;
  late Directory supportDir;

  setUp(() async {
    AlarmService.clock = () => DateTime(2026, 12, 7, 8, 0);
    env = await TestEnv.create();
    supportDir = Directory.systemTemp.createTempSync('tasktasker_img_test_');
    ImageService.supportDirProvider = () async => supportDir;
  });

  tearDown(() async {
    ImageService.supportDirProvider = getApplicationSupportDirectory;
    ImageService.pickOverride = null;
    ImageService.compressOverride = null;
    AlarmService.clock = DateTime.now;
    await env.dispose();
    if (supportDir.existsSync()) {
      try {
        supportDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  Future<String> seedValidAttachment(RoutineService svc, int taskId, List<int> bytes) async {
    final dummySrc = File('${supportDir.path}/src_${DateTime.now().microsecondsSinceEpoch}.jpg')
      ..writeAsBytesSync(bytes);
    ImageService.pickOverride = ({required bool fromCamera}) async => XFile(dummySrc.path);
    ImageService.compressOverride = (src, dst) async {
      final f = File(dst)..writeAsBytesSync(bytes);
      return f;
    };
    final saved = await svc.replaceTaskImage(taskId, fromCamera: false);
    expect(saved, isNotNull);
    return saved!;
  }

  group('N-08 · Preservação e atomicidade na substituição de anexos de imagem', () {
    test('cancelar câmera ou galeria preserva o arquivo físico e a referência da imagem anterior', () async {
      final svc = RoutineService(env.isar);
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Comprovante');

      final oldFile = await seedValidAttachment(svc, task.id, [1, 2, 3, 4, 5]);
      expect(await ImageService.isValidStoredImage(oldFile), isTrue);

      // Usuário abre o picker para trocar a foto e CANCELA (retorna null)
      ImageService.pickOverride = ({required bool fromCamera}) async => null;
      final result = await svc.replaceTaskImage(task.id, fromCamera: true);

      expect(result, isNull);
      expect(await ImageService.isValidStoredImage(oldFile), isTrue,
          reason: 'A imagem antiga deve continuar existindo em disco após cancelar a seleção.');

      final dbTask = await env.isar.tasks.get(task.id);
      expect(dbTask!.imageFileName, oldFile);
      expect(dbTask.hasImage, isTrue);
    });

    test('exceção ou arquivo vazio (0 bytes) na compressão limpa temporários e preserva anexo anterior', () async {
      final svc = RoutineService(env.isar);
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Nota fiscal');

      final oldFile = await seedValidAttachment(svc, task.id, [10, 20, 30]);

      // Cenário A: compressor grava 0 bytes
      final dummySrc = File('${supportDir.path}/bad.jpg')..writeAsBytesSync([9]);
      ImageService.pickOverride = ({required bool fromCamera}) async => XFile(dummySrc.path);
      ImageService.compressOverride = (src, dst) async => File(dst)..writeAsBytesSync([]);

      final resEmpty = await svc.replaceTaskImage(task.id);
      expect(resEmpty, isNull);
      expect(await ImageService.isValidStoredImage(oldFile), isTrue);

      // Nenhum arquivo .tmp deve ter sobrado
      final imagesDir = Directory('${supportDir.path}/task_images');
      final tmpFiles = imagesDir.listSync().where((e) => e.path.endsWith('.tmp')).toList();
      expect(tmpFiles, isEmpty);

      // Cenário B: compressor lança exceção
      ImageService.compressOverride = (src, dst) async {
        File(dst).writeAsBytesSync([1, 2]);
        throw const FileSystemException('Falha simulada de disco');
      };
      final resErr = await svc.replaceTaskImage(task.id);
      expect(resErr, isNull);
      expect(await ImageService.isValidStoredImage(oldFile), isTrue);
      expect(imagesDir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);
    });

    test('substituição bem-sucedida gera novo nome único, atualiza o banco e remove o arquivo antigo após commit', () async {
      final svc = RoutineService(env.isar);
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Foto quadro');

      final oldFile = await seedValidAttachment(svc, task.id, [1, 1, 1]);
      final newFile = await seedValidAttachment(svc, task.id, [2, 2, 2, 2]);

      expect(newFile, isNot(equals(oldFile)));
      expect(await ImageService.isValidStoredImage(newFile), isTrue);
      expect(await ImageService.getImageFile(oldFile), isNull,
          reason: 'Arquivo antigo deve ser excluído após substituição bem-sucedida.');

      final dbTask = await env.isar.tasks.get(task.id);
      expect(dbTask!.imageFileName, newFile);
      expect(dbTask.hasImage, isTrue);
    });

    test('attachTaskImage rejeita arquivo inexistente sem alterar anexo atual', () async {
      final svc = RoutineService(env.isar);
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Receita');

      final oldFile = await seedValidAttachment(svc, task.id, [7, 8, 9]);

      await expectLater(
        svc.attachTaskImage(task.id, 'arquivo_fantasma.jpg'),
        throwsA(isA<StateError>()),
      );

      final dbTask = await env.isar.tasks.get(task.id);
      expect(dbTask!.imageFileName, oldFile);
      expect(await ImageService.isValidStoredImage(oldFile), isTrue);
    });
  });
}
