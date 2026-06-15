import 'dart:async';
import 'package:flutter_blue/flutter_blue.dart';
import '../../realmega/running_log_manager.dart';
import '../../util/ble_manager.dart';
import 'ble_protocol.dart';

/// BLE communication manager.
///
/// Handles bidirectional communication with the BLE device,
/// including sending commands and receiving notifications.
class BleCommunication {
  /// Currently connected BLE device
  // ignore: unused_field
  BluetoothDevice? _device;

  /// Target BLE service
  // ignore: unused_field
  BluetoothService? _service;

  /// Write characteristic
  BluetoothCharacteristic? _writeCharacteristic;

  /// Notify characteristic
  BluetoothCharacteristic? _notifyCharacteristic;

  /// Notification data stream subscription
  StreamSubscription<List<int>>? _notifySubscription;

  /// Pending response completers keyed by command byte
  final Map<int, Completer<BleResponse>> _responseCompleters = {};

  /// Broadcast response stream for listeners
  final StreamController<BleResponse> _responseController =
      StreamController<BleResponse>.broadcast();

  /// Initializes communication with the given connected device.
  ///
  /// [device] An already-connected BluetoothDevice
  ///
  /// Returns true if initialization succeeds.
  Future<bool> initialize(BluetoothDevice device) async {
    try {
      _device = device;

      // Discover services
      final services = await BleManager.discoverServices(device);

      // Find target service
      BluetoothService? targetService;
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() ==
            BleProtocol.serviceUuid.toLowerCase()) {
          targetService = service;
          break;
        }
      }

      if (targetService == null) {
        RunningLogManager.instance.addLog("Target service not found");
        return false;
      }

      _service = targetService;

      // Find write and notify characteristics
      for (var characteristic in targetService.characteristics) {
        final uuid = characteristic.uuid.toString().toLowerCase();
        if (uuid == BleProtocol.writeCharacteristicUuid.toLowerCase()) {
          _writeCharacteristic = characteristic;
        } else if (uuid == BleProtocol.notifyCharacteristicUuid.toLowerCase()) {
          _notifyCharacteristic = characteristic;
        }
      }

      if (_writeCharacteristic == null || _notifyCharacteristic == null) {
        RunningLogManager.instance.addLog("Target characteristics not found");
        return false;
      }

      // Enable notifications
      await _notifyCharacteristic!.setNotifyValue(true);

      // Listen for notification data
      _notifySubscription = _notifyCharacteristic!.value.listen((data) {
        _handleNotifyData(data);
      });

      return true;
    } catch (e) {
      RunningLogManager.instance.addLog(e.toString());
      return false;
    }
  }

  /// Handles incoming notification data from the device.
  void _handleNotifyData(List<int> data) {
    RunningLogManager.instance.addLog(
        "Notify data: ${data.map((b) => b.toRadixString(16).toUpperCase()).join(' ')}");
    // Parse reply packet
    final response = BleProtocol.parseReplyPacket(data);
    if (response == null) {
      RunningLogManager.instance.addLog("Notify data is empty");
      return;
    }

    RunningLogManager.instance.addLog(
        "Parsed response cmd: ${response.cmd.toRadixString(16)}, err: ${response.err.toRadixString(16)}, data: ${response.data.map((e) => e.toRadixString(16)).join(' ')}");

    // Complete the corresponding completer
    final completer = _responseCompleters.remove(response.cmd);
    if (completer != null && !completer.isCompleted) {
      completer.complete(response);
    }

    // Broadcast to response stream
    _responseController.add(response);
  }

  /// Sends a command and waits for a reply.
  ///
  /// [cmd] Command byte
  /// [data] Optional data payload
  /// [timeout] Reply timeout (default 5 seconds)
  ///
  /// Returns the parsed response, or null on timeout/failure.
  Future<BleResponse?> sendCommand(
    int cmd, {
    List<int>? data,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (_writeCharacteristic == null) return null;

    // Build packet
    final packet = BleProtocol.buildSendPacket(cmd, data: data);

    // Create completer to wait for reply
    final completer = Completer<BleResponse>();
    _responseCompleters[cmd] = completer;

    try {
      // Send packet
      await _writeCharacteristic!.write(packet, withoutResponse: false);

      // Wait for reply with timeout
      BleResponse? response;
      try {
        response = await completer.future.timeout(timeout);
      } catch (e) {
        _responseCompleters.remove(cmd);
        return null;
      }

      return response;
    } catch (e) {
      _responseCompleters.remove(cmd);
      return null;
    }
  }

  /// Sends a command without waiting for a reply.
  ///
  /// [cmd] Command byte
  /// [data] Optional data payload
  ///
  /// Returns true if send succeeds.
  Future<bool> sendCommandWithoutResponse(
    int cmd, {
    List<int>? data,
  }) async {
    if (_writeCharacteristic == null) return false;

    try {
      final packet = BleProtocol.buildSendPacket(cmd, data: data);
      RunningLogManager.instance.addLog(
          "Send data: ${packet.map((b) => b.toRadixString(16).toUpperCase()).join(' ')}");
      await _writeCharacteristic!.write(packet, withoutResponse: true);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Response notification stream.
  Stream<BleResponse> get responseStream => _responseController.stream;

  /// Releases all resources.
  void dispose() {
    _notifySubscription?.cancel();
    _responseCompleters.clear();
    _responseController.close();
    _device = null;
    _service = null;
    _writeCharacteristic = null;
    _notifyCharacteristic = null;
  }

  // ==================== Convenience Methods ====================

  /// Sends temperature setting (0.1°C units, range: 600-1200).
  Future<void> setTemperature(int temperature) async {
    sendCommandWithoutResponse(
      BleCommand.tempLevelSet.value,
      data: [temperature & 0xFF, (temperature >> 8) & 0xFF],
    );
  }

  /// Requests current temperature from the device.
  Future<void> getTemperature() async {
    sendCommandWithoutResponse(BleCommand.tempLevelGet.value);
  }

  /// Sends timer setting.
  ///
  /// [seconds] Duration in seconds, range: 3600-86400
  /// [gearNumber] Optional gear (0=Green, 1=Yellow, 2=White)
  Future<void> setTimer(int seconds, {int? gearNumber}) async {
    final List<int> data = [];
    if (gearNumber != null) {
      data.add(gearNumber & 0xFF); // Gear number (1 byte)
    }
    // Timer seconds (4 bytes, little-endian)
    data.addAll([
      seconds & 0xFF,
      (seconds >> 8) & 0xFF,
      (seconds >> 16) & 0xFF,
      (seconds >> 24) & 0xFF,
    ]);
    sendCommandWithoutResponse(BleCommand.timeGapSet.value, data: data);
  }

  /// Requests current timer setting.
  ///
  /// [gearNumber] Optional gear (0=Green, 1=Yellow, 2=White)
  Future<void> getTimer({int? gearNumber}) async {
    List<int>? data;
    if (gearNumber != null) {
      data = [gearNumber & 0xFF];
    }
    sendCommandWithoutResponse(BleCommand.timeGapGet.value, data: data);
  }

  /// Sends work mode setting.
  ///
  /// [mode] 0=mosquito repellent, 1=fragrance diffuser
  /// [gear] 0=normal/refreshing, 1=strong/sleep
  Future<void> setWorkMode(int mode, int gear) async {
    sendCommandWithoutResponse(
      BleCommand.workSet.value,
      data: [mode & 0xFF, gear & 0xFF],
    );
  }

  /// Requests current work mode from the device.
  Future<void> getWorkMode() async {
    sendCommandWithoutResponse(BleCommand.workGet.value);
  }

  /// Sends APP authentication with 8-byte random data.
  Future<void> appAuth(List<int> randomData) async {
    if (randomData.length != 8) {
      throw ArgumentError('Random data must be exactly 8 bytes');
    }
    sendCommandWithoutResponse(BleCommand.appAuth.value, data: randomData);
  }

  /// Sends MCU authentication with 8-byte auth data.
  Future<void> mcuAuth(List<int> authData) async {
    if (authData.length != 8) {
      throw ArgumentError('Auth data must be exactly 8 bytes');
    }
    sendCommandWithoutResponse(BleCommand.mcuAuth.value, data: authData);
  }
}