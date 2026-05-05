/// BLE Service
/// Manages all Bluetooth Low Energy communication with the PostureCap device.
/// Uses flutter_blue_plus to scan, connect, and exchange data.
///
/// BLE UUIDs match the XIAO ESP32-C3 firmware (Nordic UART Service):
///   Service:              6E400001-B5A3-F393-E0A9-E50E24DCCA9E
///   TX Characteristic:    6E400003-B5A3-F393-E0A9-E50E24DCCA9E  (Notify)
///   RX Characteristic:    6E400002-B5A3-F393-E0A9-E50E24DCCA9E  (Write)
///   TIME Characteristic:  6E400004-B5A3-F393-E0A9-E50E24DCCA9E  (Write)
///
/// Protocols:
///   TIME sync  — writes Unix epoch as ASCII digits to the TIME char (6E400004).
///   DOWNLOAD   — ACK-based line-by-line protocol ending with "EOF".
///   CLEAR      — writes "CLEAR" to RX to wipe flash.
///   STATUS      — writes "STATUS" to RX; device responds "used/total".
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

const String _kServiceUuid  = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
const String _kTxCharUuid   = '6e400003-b5a3-f393-e0a9-e50e24dcca9e'; // Notify (cap→phone)
const String _kRxCharUuid   = '6e400002-b5a3-f393-e0a9-e50e24dcca9e'; // Write  (phone→cap)
const String _kTimeCharUuid = '6e400004-b5a3-f393-e0a9-e50e24dcca9e'; // Write  (time sync)
const String _kDeviceName   = 'PostureCap';

/// Connection state enum for UI binding.
enum BleConnectionState {
  disconnected,
  scanning,
  connecting,
  connected,
  syncing,
  ready,
  failed,
}

/// Holds a single live sensor reading from the BLE notify stream.
class SensorReading {
  final double pitch;
  final double roll;
  final DateTime receivedAt;

  const SensorReading({
    required this.pitch,
    required this.roll,
    required this.receivedAt,
  });
}

/// Manages scanning, connection, and data exchange with PostureCap.
class BleService extends ChangeNotifier {
  BleConnectionState _state = BleConnectionState.disconnected;
  BleConnectionState get state => _state;

  BluetoothDevice? _device;
  BluetoothDevice? get device => _device;

  BluetoothCharacteristic? _txChar;   // cap → phone (Notify)
  BluetoothCharacteristic? _rxChar;   // phone → cap (Write commands)
  BluetoothCharacteristic? _timeChar; // phone → cap (Write time sync only)

  bool _useWriteWithoutResponse = false;

  String? _connectedDeviceName;
  String? get connectedDeviceName => _connectedDeviceName;

  bool get isConnected =>
      _state == BleConnectionState.connected ||
      _state == BleConnectionState.ready;

  final StreamController<SensorReading> _sensorStreamCtrl =
      StreamController<SensorReading>.broadcast();
  Stream<SensorReading> get sensorStream => _sensorStreamCtrl.stream;

  SensorReading? _lastReading;
  SensorReading? get lastReading => _lastReading;

  // NOTE: This is a broadcast stream — subscribers must be registered BEFORE
  // sending a command that triggers a response from the cap.
  final StreamController<String> _rawLineCtrl =
      StreamController<String>.broadcast();
  Stream<String> get rawLineStream => _rawLineCtrl.stream;

  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connStateSub;
  StreamSubscription<List<int>>? _notifySub;

  // BLE MTU is typically 20–244 bytes. Long lines may be split across multiple
  // notifications. We accumulate bytes here and emit complete lines on '\n'.
  String _lineBuffer = '';

  DateTime? _lastTimeSyncAt;
  DateTime? get lastTimeSyncAt => _lastTimeSyncAt;

  DateTime? _sessionStartTime;
  DateTime? get sessionStartTime => _sessionStartTime;

  String get wearTimeDisplay {
    if (_sessionStartTime == null) return '0m';
    final diff = DateTime.now().difference(_sessionStartTime!);
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  // SCAN & CONNECT

  Future<void> startScan() async {
    if (_state == BleConnectionState.scanning) return;
    _setState(BleConnectionState.scanning);

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
        withNames: [_kDeviceName],
      );

      _scanSub = FlutterBluePlus.scanResults.listen((results) async {
        if (results.isNotEmpty) {
          await FlutterBluePlus.stopScan();
          await _connect(results.first.device);
        }
      });

      await Future.delayed(const Duration(seconds: 16));
      if (_state == BleConnectionState.scanning) {
        _setState(BleConnectionState.failed);
      }
    } catch (e) {
      debugPrint('[BLE] Scan error: $e');
      _setState(BleConnectionState.failed);
    }
  }

  Future<void> _connect(BluetoothDevice device) async {
    _setState(BleConnectionState.connecting);
    _device = device;
    _connectedDeviceName = device.platformName;

    try {
      await device.connect(
        license: License.free,
        timeout: const Duration(seconds: 10),
      );

      _connStateSub = device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) {
          _handleDisconnect();
        }
      });

      _setState(BleConnectionState.connected);
      await _discoverServices();
      await _syncTime();
    } catch (e) {
      debugPrint('[BLE] Connect error: $e');
      _setState(BleConnectionState.failed);
    }
  }

  // SERVICE DISCOVERY

  Future<void> _discoverServices() async {
    if (_device == null) return;
    final services = await _device!.discoverServices();

    debugPrint('[BLE] ════════════════════════════════════════');
    debugPrint('[BLE] DISCOVERED ${services.length} SERVICE(S):');

    for (final svc in services) {
      debugPrint('[BLE] SERVICE: ${svc.uuid}');
      for (final char in svc.characteristics) {
        final p = char.properties;
        debugPrint('[BLE]   CHAR: ${char.uuid}'
            ' | notify=${p.notify} write=${p.write}'
            ' writeNoResp=${p.writeWithoutResponse} read=${p.read}');
      }
    }
    debugPrint('[BLE] ════════════════════════════════════════');

    for (final svc in services) {
      if (svc.uuid.toString().toLowerCase() == _kServiceUuid) {
        debugPrint('[BLE] ✓ Matched NUS service');
        for (final char in svc.characteristics) {
          final uuid = char.uuid.toString().toLowerCase();

          if (uuid == _kTxCharUuid) {
            _txChar = char;
            debugPrint('[BLE] ✓ TX (notify) char found');
            await _subscribeNotify(char);
          }

          if (uuid == _kRxCharUuid) {
            _rxChar = char;
            _useWriteWithoutResponse =
                char.properties.write ? false : true;
            debugPrint('[BLE] ✓ RX (write) char found'
                ' | withoutResponse=$_useWriteWithoutResponse');
          }

          if (uuid == _kTimeCharUuid) {
            _timeChar = char;
            debugPrint('[BLE] ✓ TIME (write) char found');
          }
        }
        break;
      }
    }

    if (_rxChar == null || _txChar == null) {
      debugPrint('[BLE] ⚠ UUID match failed — using property fallback.');
      debugPrint('[BLE] ⚠ Update UUID constants in ble_service.dart!');

      for (final svc in services) {
        final svcStr = svc.uuid.toString().toLowerCase();
        if (svcStr.contains('1800') || svcStr.contains('1801')) continue;

        for (final char in svc.characteristics) {
          if (_txChar == null && char.properties.notify) {
            _txChar = char;
            debugPrint('[BLE] ✓ TX fallback: ${char.uuid}');
            await _subscribeNotify(char);
          }
          if (_rxChar == null &&
              (char.properties.write ||
                  char.properties.writeWithoutResponse)) {
            _rxChar = char;
            _useWriteWithoutResponse =
                char.properties.write ? false : true;
            debugPrint('[BLE] ✓ RX fallback: ${char.uuid}');
          }
        }
      }
    }

    if (_rxChar == null) {
      debugPrint('[BLE] ✗ CRITICAL: No writable char — commands cannot be sent!');
    }
    if (_txChar == null) {
      debugPrint('[BLE] ✗ WARNING: No notify char — cannot receive data!');
    }
    if (_timeChar == null) {
      debugPrint('[BLE] ⚠ TIME char not found — time sync will use RX char.');
    }
  }

  // NOTIFICATION HANDLER — with line reassembly buffer

  Future<void> _subscribeNotify(BluetoothCharacteristic char) async {
    await char.setNotifyValue(true);

    _notifySub = char.onValueReceived.listen((bytes) {
      // Accumulate raw bytes into the buffer.
      // BLE MTU can split a logical line across multiple notifications.
      _lineBuffer += utf8.decode(bytes, allowMalformed: true);

      // Emit every complete line (terminated by \n).
      while (_lineBuffer.contains('\n')) {
        final idx = _lineBuffer.indexOf('\n');
        final line = _lineBuffer.substring(0, idx).trim();
        _lineBuffer = _lineBuffer.substring(idx + 1);

        if (line.isEmpty) continue;
        debugPrint('[BLE] LINE: $line');

        // Emit to all listeners (download handler, storage handler, etc.)
        _rawLineCtrl.add(line);

        // Parse live sensor readings: "LIVE,pitch,roll"
        if (line.startsWith('LIVE,')) {
          final parts = line.split(',');
          if (parts.length >= 3) {
            final pitch = double.tryParse(parts[1]) ?? 0.0;
            final roll  = double.tryParse(parts[2]) ?? 0.0;
            final reading = SensorReading(
              pitch: pitch,
              roll: roll,
              receivedAt: DateTime.now(),
            );
            _lastReading = reading;
            _sessionStartTime ??= DateTime.now();
            _sensorStreamCtrl.add(reading);
            notifyListeners();
          }
        }
      }
    });
  }

  // TIME SYNC

  /// Internal — called automatically after connection.
  Future<void> _syncTime() async {
    _setState(BleConnectionState.syncing);
    await syncTime();
    await Future.delayed(const Duration(milliseconds: 1500));
    _setState(BleConnectionState.ready);
    notifyListeners();
  }

  /// Public time sync — can be triggered from UI.
  ///
  /// Writes the current Unix epoch (seconds) as plain ASCII digits to the
  /// dedicated TIME characteristic (6E400004).  Falls back to the RX
  /// characteristic if the TIME char was not discovered.
  ///
  /// ⚠ The firmware expects ONLY the epoch digits — NO "TIME:" prefix.
  Future<void> syncTime() async {
    final epoch = (DateTime.now().millisecondsSinceEpoch / 1000).floor();
    final epochStr = epoch.toString(); // e.g. "1775730000"

    if (_timeChar != null) {
      // Preferred: write to the dedicated time characteristic
      try {
        await _timeChar!.write(
          utf8.encode(epochStr),
          withoutResponse: false,
        );
        debugPrint('[BLE] TIME synced via TIME char: $epochStr');
      } catch (e) {
        debugPrint('[BLE] TIME char write error: $e — falling back to RX');
        await _writeRx(epochStr);
      }
    } else {
      // Fallback: write plain epoch to RX char
      await _writeRx(epochStr);
      debugPrint('[BLE] TIME synced via RX char (fallback): $epochStr');
    }

    _lastTimeSyncAt = DateTime.now();
    notifyListeners();
  }

  // DOWNLOAD  (ACK-based, handshake protocol)

  /// Downloads all posture logs from the cap using the ACK handshake protocol.
  ///
  /// Protocol:
  ///   1. App subscribes to rawLineStream            (BEFORE sending command)
  ///   2. App waits 3 s for ESP32 to be ready
  ///   3. App → Cap: "DOWNLOAD"
  ///   4. Cap → App: one CSV line, then waits for ACK
  ///   5. App → Cap: "ACK"
  ///   6. Steps 4–5 repeat until…
  ///   7. Cap → App: "EOF"
  ///
  /// If the cap has no data it sends just "EOF" immediately.
  ///
  /// [onLine]     — called for each received data line (before ACK is sent).
  /// [onProgress] — called with (linesReceived, isComplete) after each line.
  ///
  /// Returns the list of raw CSV lines (empty list = no data on cap).
  /// Returns null on hard failure (BLE not ready).
  Future<List<String>?> downloadData({
    required void Function(String line) onLine,
    required void Function(int count, bool complete) onProgress,
  }) async {
    if (!isConnected || _rxChar == null || _txChar == null) {
      debugPrint('[BLE] Download aborted — not connected or chars missing');
      return null;
    }

    final lines = <String>[];
    final completer = Completer<List<String>>();
    StreamSubscription<String>? sub;

    sub = rawLineStream.listen((line) async {
      if (completer.isCompleted) return;

      if (line == 'EOF') {
        debugPrint('[BLE] Download EOF received — ${lines.length} line(s)');
        await sub?.cancel();
        onProgress(lines.length, true);
        completer.complete(lines);
        return;
      }

      // Ignore live readings that arrive during download
      if (line.startsWith('LIVE,')) return;

      // Valid data line
      lines.add(line);
      onLine(line);
      onProgress(lines.length, false);
      debugPrint('[BLE] Download line #${lines.length}: $line');

      // Send ACK so cap sends the next line
      await Future.delayed(const Duration(milliseconds: 80)); // debounce
      await _writeRx('ACK');
    });

    debugPrint('[BLE] Download: waiting 3 s before sending DOWNLOAD command…');
    await Future.delayed(const Duration(seconds: 3));

    debugPrint('[BLE] Sending DOWNLOAD command');
    final sent = await _writeRxWithResult('DOWNLOAD');
    if (!sent) {
      sub.cancel();
      debugPrint('[BLE] Download: DOWNLOAD command write failed');
      return null; // signals hard failure to the UI
    }

    Future.delayed(const Duration(seconds: 90), () {
      if (!completer.isCompleted) {
        debugPrint('[BLE] Download: timeout after 90 s — completing with '
            '${lines.length} line(s)');
        sub?.cancel();
        completer.complete(lines);
      }
    });

    return completer.future;
  }

  // CLEAR DATA

  Future<void> clearCapData() async => _writeRx('CLEAR');

  // STORAGE QUERY

  /// Sends "SPACE" and returns the filesystem info from the cap.
  ///
  /// Firmware response format (after this fix):
  ///   "totalBytes/usedBytes/freeBytes"
  ///   e.g. "1441792/8192/1433600"
  ///
  /// Returns null on timeout or failure.
  Future<String?> queryStorage() async {
    if (!isConnected) return null;

    final completer = Completer<String?>();
    StreamSubscription<String>? sub;

    // Subscribe BEFORE sending command.
    // Response is 3 numbers separated by '/' e.g. "1441792/8192/1433600"
    sub = rawLineStream.listen((line) {
      if (completer.isCompleted) return;
      final trimmed = line.trim();
      // Must contain exactly 2 slashes and only digits+slashes — avoids
      // matching CSV data rows or LIVE readings.
      final parts = trimmed.split('/');
      if (parts.length == 3 &&
          parts.every((p) => p.isNotEmpty && int.tryParse(p) != null) &&
          !trimmed.startsWith('LIVE,')) {
        sub?.cancel();
        completer.complete(trimmed);
      }
    });

    // "SPACE" is the BLE command in firmware RxCallbacks::onWrite().
    // NOTE: "STATUS" only works over the Serial/USB monitor — NOT over BLE.
    await _writeRx('SPACE');
    debugPrint('[BLE] → SPACE (storage query)');

    Future.delayed(const Duration(seconds: 8), () {
      sub?.cancel();
      if (!completer.isCompleted) completer.complete(null);
    });

    return completer.future;
  }

  // DISCONNECT

  Future<void> disconnect() async {
    await _scanSub?.cancel();
    await _notifySub?.cancel();
    await _connStateSub?.cancel();
    await _device?.disconnect();
    _handleDisconnect();
  }

  void _handleDisconnect() {
    _device = null;
    _txChar = null;
    _rxChar = null;
    _timeChar = null;
    _connectedDeviceName = null;
    _sessionStartTime = null;
    _lastReading = null;
    _lineBuffer = '';
    _setState(BleConnectionState.disconnected);
  }

  // HELPERS

  /// Writes [msg] to the RX characteristic. Returns true on success.
  Future<bool> _writeRxWithResult(String msg) async {
    if (_rxChar == null) return false;
    try {
      await _rxChar!.write(
        utf8.encode(msg),
        withoutResponse: _useWriteWithoutResponse,
      );
      debugPrint('[BLE] → "$msg"');
      return true;
    } catch (e) {
      debugPrint('[BLE] Write error for "$msg": $e');
      return false;
    }
  }

  /// Writes [msg] to RX characteristic (fire-and-forget, logs errors).
  Future<void> _writeRx(String msg) => _writeRxWithResult(msg);

  void _setState(BleConnectionState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _notifySub?.cancel();
    _connStateSub?.cancel();
    _sensorStreamCtrl.close();
    _rawLineCtrl.close();
    super.dispose();
  }
}
