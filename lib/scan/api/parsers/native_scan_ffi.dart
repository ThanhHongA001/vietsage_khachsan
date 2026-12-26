import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _NativeTransform = UintPtr Function(Uint32, Pointer<Uint8>, UintPtr);
typedef _Transform = int Function(int, Pointer<Uint8>, int);

final _Transform? _transform = _loadTransform();

_Transform? _loadTransform() {
  final String library;
  if (Platform.isAndroid || Platform.isLinux) {
    library = 'libvietsage_scan.so';
  } else if (Platform.isWindows) {
    library = 'vietsage_scan.dll';
  } else {
    return null;
  }
  try {
    return DynamicLibrary.open(
      library,
    ).lookupFunction<_NativeTransform, _Transform>('vietsage_scan_transform');
  } on ArgumentError {
    return null;
  }
}

String? normalizeNativeQr(String value) => _run(0, value);
String? extractNativeOcrName(String value) => _run(1, value);

String? _run(int operation, String value) {
  final transform = _transform;
  if (transform == null) return null;
  final bytes = utf8.encode(value);
  if (bytes.isEmpty) return '';
  final buffer = malloc<Uint8>(bytes.length);
  try {
    buffer.asTypedList(bytes.length).setAll(0, bytes);
    final length = transform(operation, buffer, bytes.length);
    return utf8.decode(buffer.asTypedList(length));
  } finally {
    malloc.free(buffer);
  }
}
