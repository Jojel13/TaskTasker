import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/image_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestEnv srcEnv;
  late TestEnv dstEnv;
  late Directory srcSupport;
  late Directory dstSupport;

  setUp(() async {
    srcEnv = await TestEnv.create();
    dstEnv = await TestEnv.create();
    srcSupport = Directory.systemTemp.createTempSync('tt_bkp_src_');
    dstSupport = Directory.systemTemp.createTempSync('tt_bkp_dst_');
  });

  tearDown(() async {
    ImageService.supportDirProvider = () async => throw UnimplementedError();
    await srcEnv.dispose();
    await dstEnv.dispose();
    if (srcSupport.existsSync()) srcSupport.deleteSync(recursive: true);
    if (dstSupport.existsSync()) dstSupport.deleteSync(recursive: true);
  });

  test('round-trip completo .ZIP preserva entidades, XP e bytes reais das imagens em task_images/', () async {
    ImageService.supportDirProvider = () async => srcSupport;
    final imgDir = await ImageService.ensureImagesDir();
    final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 0xFF, 0xD9]);
    final imgFile = File('${imgDir.path}/img_task_real.jpg');
    await imgFile.writeAsBytes(fakeJpeg, flush: true);

    final svc = RoutineService(srcEnv.isar);
    final r = await svc.createRoutine();
    final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final t = await svc.addTask(morning.id, 'Foto da lousa');
    await srcEnv.isar.writeTxn(() async {
      t.imageFileName = 'img_task_real.jpg';
      t.hasImage = true;
      await srcEnv.isar.tasks.put(t);
      final p = (await srcEnv.isar.userProfiles.get(1))!;
      p.totalXP = 777;
      await srcEnv.isar.userProfiles.put(p);
    });

    final zipBytes = await BackupService(srcEnv.isar).exportCompleteBackupBytes();
    expect(zipBytes, isNotEmpty);

    // Restaura em banco e diretório de suporte completamente limpos
    ImageService.supportDirProvider = () async => dstSupport;
    final res = await BackupService(dstEnv.isar).importCompleteBackupBytes(zipBytes);
    expect(res.isSuccess, isTrue);
    expect(res.attachmentsRestored, 1);
    expect(res.missingAttachmentsCleared, 0);

    final restoredProfile = await dstEnv.isar.userProfiles.get(1);
    expect(restoredProfile?.totalXP, 777);

    final restoredTask = await dstEnv.isar.tasks.filter().textEqualTo('Foto da lousa').findFirst();
    expect(restoredTask?.hasImage, isTrue);
    expect(restoredTask?.imageFileName, 'img_task_real.jpg');

    final restoredFile = await ImageService.getImageFile('img_task_real.jpg');
    expect(restoredFile, isNotNull);
    expect(await restoredFile!.readAsBytes(), equals(fakeJpeg));
  });

  test('rejeita ZIP com tentativa de Zip-Slip sem apagar dados existentes', () async {
    ImageService.supportDirProvider = () async => dstSupport;
    final svc = RoutineService(dstEnv.isar);
    final r = await svc.createRoutine();
    final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    await svc.addTask(m.id, 'Tarefa existente segura');

    final malicious = Archive()
      ..addFile(ArchiveFile.bytes('attachments/../../evil.jpg', [1, 2, 3]))
      ..addFile(ArchiveFile.bytes('manifest.json', utf8.encode('{}')))
      ..addFile(ArchiveFile.bytes('backup.json', utf8.encode('{}')));
    final zipBytes = Uint8List.fromList(ZipEncoder().encode(malicious));

    expect(
      () => BackupService(dstEnv.isar).importCompleteBackupBytes(zipBytes),
      throwsA(isA<FormatException>()),
    );

    final stillThere = await dstEnv.isar.tasks.filter().textEqualTo('Tarefa existente segura').findFirst();
    expect(stillThere, isNotNull);
  });

  test('rejeita ZIP com SHA-256 adulterado sem corromper o banco', () async {
    ImageService.supportDirProvider = () async => srcSupport;
    final imgDir = await ImageService.ensureImagesDir();
    await File('${imgDir.path}/img_ok.jpg').writeAsBytes([10, 20, 30], flush: true);
    final svc = RoutineService(srcEnv.isar);
    final r = await svc.createRoutine();
    final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final t = await svc.addTask(m.id, 'Original');
    await srcEnv.isar.writeTxn(() async {
      t.imageFileName = 'img_ok.jpg';
      t.hasImage = true;
      await srcEnv.isar.tasks.put(t);
    });
    final validZip = await BackupService(srcEnv.isar).exportCompleteBackupBytes();

    // Adultera os bytes da imagem dentro do ZIP mantendo o manifesto antigo
    final archive = ZipDecoder().decodeBytes(validZip);
    final tampered = Archive();
    for (final f in archive.files) {
      if (f.name == 'attachments/img_ok.jpg') {
        tampered.addFile(ArchiveFile.bytes(f.name, [99, 99, 99]));
      } else {
        tampered.addFile(ArchiveFile.bytes(f.name, f.readBytes()!));
      }
    }
    final badZip = Uint8List.fromList(ZipEncoder().encode(tampered));

    ImageService.supportDirProvider = () async => dstSupport;
    await dstEnv.isar.writeTxn(() async {
      final p = (await dstEnv.isar.userProfiles.get(1))!;
      p.totalXP = 55;
      await dstEnv.isar.userProfiles.put(p);
    });

    expect(
      () => BackupService(dstEnv.isar).importCompleteBackupBytes(badZip),
      throwsA(isA<FormatException>()),
    );
    expect((await dstEnv.isar.userProfiles.get(1))?.totalXP, 55);
  });

  test('backup JSON com userProfile null recria singleton, limpa imagem ausente e cancela sonecas antigas', () async {
    ImageService.supportDirProvider = () async => dstSupport;
    await AlarmService.scheduleHabitSnooze(habitId: 'old-habit', text: 'Antigo', minutes: 10);
    expect(dstEnv.fakeNotifs.activeScheduled.containsKey(AlarmService.habitSnoozeId('old-habit')), isTrue);

    final jsonStr = jsonEncode({
      'version': 5,
      'userProfile': null,
      'blueHabits': [],
      'routines': [],
      'routineDays': [],
      'tasks': [
        {
          'id': 10,
          'text': 'Sem arquivo',
          'createdAt': DateTime(2026, 12, 1).toIso8601String(),
          'sortOrder': 0,
          'color': 'standard',
          'status': 'active',
          'frequency': 'daily',
          'frequencyDays': [],
          'hasImage': true,
          'imageFileName': 'missing.jpg',
        }
      ],
      'xpEvents': [],
    });

    await BackupService(dstEnv.isar).importBackupData(jsonStr);

    final profile = await dstEnv.isar.userProfiles.get(1);
    expect(profile, isNotNull);
    final task = await dstEnv.isar.tasks.get(10);
    expect(task?.hasImage, isFalse);
    expect(task?.imageFileName, isNull);
    expect(
      dstEnv.fakeNotifs.activeScheduled.containsKey(AlarmService.habitSnoozeId('old-habit')),
      isFalse,
      reason: 'Sonecas antigas devem ser canceladas após restaurar backup.',
    );
    final _ = sha256.convert([1]).toString();
  });
}
