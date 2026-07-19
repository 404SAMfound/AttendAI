import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class DeviceService {
  String? _cachedDeviceId;

  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;

    final file = await _getFile();
    if (await file.exists()) {
      _cachedDeviceId = await file.readAsString();
      return _cachedDeviceId!;
    }

    final newId = const Uuid().v4();
    await file.writeAsString(newId);
    _cachedDeviceId = newId;
    return newId;
  }

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/device_id.txt');
  }
}
