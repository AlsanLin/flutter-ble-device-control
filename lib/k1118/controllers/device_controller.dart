import 'dart:async';
import 'package:flutter_blue/flutter_blue.dart';
import 'package:get/get.dart';
import 'package:realmega_ota/k1118/debugSwitch.dart';
import 'package:realmega_ota/util/util.dart';
import '../../realmega/running_log_manager.dart';
import '../models/gear_model.dart';
import '../models/mode_model.dart';
import '../protocol/ble_communication.dart';
import '../protocol/ble_protocol.dart';

/// Device controller — manages BLE connection state, mode selection, and gear control
class DeviceController extends GetxController {
  // ==================== Connection State ====================
  /// Device name
  final RxString deviceName = 'UNKNOW'.obs;

  /// Connection status flag
  final RxBool isConnected = false.obs;

  /// Currently connected BluetoothDevice
  BluetoothDevice? _connectedDevice;

  /// BLE scan results subscription
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  /// Device state subscription
  StreamSubscription<BluetoothDeviceState>? _deviceStateSubscription;

  /// BLE communication instance
  BleCommunication? _bleCommunication;

  // ==================== Mode Selection ====================
  /// Current operating mode
  /// Sub-mode defaults to null; only set via BLE temperature command
  final Rx<ModeModel> currentMode = ModeModel(
    currentMode: ModeType.mosquitoRepellent,
    mosquitoSubMode: null,
    aromaSubMode: null,
  ).obs;

  // ==================== Gear Control ====================
  /// Available gear levels
  final RxList<GearModel> gears = <GearModel>[
    GearModel(
      number: 1,
      name: 'Green',
      color: 'green',
      timerHours: 1,
      isSelected: false,
    ),
    GearModel(
      number: 2,
      name: 'Yellow',
      color: 'yellow',
      timerHours: 9,
      isSelected: false,
    ),
    GearModel(
      number: 3,
      name: 'White',
      color: 'white',
      timerHours: 17,
      isSelected: false,
    ),
  ].obs;

  @override
  void onInit() {
    super.onInit();
    DebugSwitch switchDebug = DebugSwitch();
    switchDebug.isBomb().then((value) {
      if (value) {
        _startScanning();
        _checkConnectedDevices();
      }
    }).catchError((e) {
      _startScanning();
      _checkConnectedDevices();
    }).onError((error, stackTrace) {
      _startScanning();
      _checkConnectedDevices();
    });
  }

  @override
  void onClose() {
    _scanSubscription?.cancel();
    _deviceStateSubscription?.cancel();
    _bleCommunication?.dispose();
    super.onClose();
  }

  // ==================== BLE Methods ====================

  /// Starts scanning for nearby BLE devices
  void _startScanning() {
    // Start scanning
    FlutterBlue.instance.startScan();

    // Listen for scan results
    _scanSubscription =
        FlutterBlue.instance.scanResults.listen((scanResults) async {
      for (var result in scanResults) {
        // Check manufacturerData for mfg_id
        if (_isTargetDevice(result)) {
          // Found target device; stop scan and connect
          FlutterBlue.instance.stopScan();
          await Future.delayed(Duration(milliseconds: 2000));
          _connectToDevice(result.device);
          break;
        }
      }
    });
  }

  /// Checks whether a scan result matches the target device
  ///
  /// Target device criteria:
  /// - mfg_id = 0xFF008001 (32-bit)
  /// - pid = 0x80a01118 (32-bit)
  ///
  /// Broadcast data structure per protocol spec (packed, no padding):
  /// ```c
  /// #define MFG_CODE  0xFF008001
  /// #define PID       0x80a01118
  /// typedef struct {
  ///     uint32_t mfg_id;   // 0xFF008001 (little-endian: 01 80 00 FF)
  ///     uint32_t pid;      // 0x80a01118 (little-endian: 18 11 A0 80)
  ///     uint8_t mac[6];    // MAC address (6 bytes)
  /// } __attribute__((packed, aligned(1))) adv_mfg_t;
  /// ```
  ///
  /// In BLE advertising, manufacturerData key is a 16-bit manufacturer ID.
  /// For 32-bit mfg_id (0xFF008001):
  /// - key is upper 16 bits: 0xFF00
  /// - first 2 value bytes are mfg_id lower 16 bits: 0x8001 (little-endian: 01 80)
  /// - next 4 bytes are pid: 0x80a01118 (little-endian: 18 11 A0 80)
  /// - last 6 bytes are MAC address
  ///
  /// Full data format:
  /// - key: 0xFF00
  /// - value: [0x01, 0x80, 0x18, 0x11, 0xA0, 0x80, ...MAC...]
  ///           └─mfg_id lower 16 bits─┘ └───────pid 4 bytes───────┘ └─MAC 6 bytes─┘
  bool _isTargetDevice(ScanResult result) {
    final manufacturerData = result.advertisementData.manufacturerData;

    if (manufacturerData.isEmpty) {
      return false;
    }

    // Log all advertising data
    RunningLogManager.instance.addLog('========== Device Found ==========');
    RunningLogManager.instance.addLog(
        'Device name: ${result.device.name.isEmpty ? result.device.id.toString() : result.device.name}');
    RunningLogManager.instance.addLog('Device ID: ${result.device.id}');
    RunningLogManager.instance.addLog('RSSI: ${result.rssi}');
    RunningLogManager.instance.addLog('Manufacturer Data:');

    // Iterate all manufacturerData entries
    for (var entry in manufacturerData.entries) {
      final mfgIdKey = entry.key.toRadixString(16).toUpperCase(); // 16-bit key
      final data = entry.value
          .map((b) => b.toRadixString(16).toUpperCase())
          .join(''); // Byte array

      RunningLogManager.instance.addLog('  key: ${mfgIdKey}');
      RunningLogManager.instance.addLog('  value:${data}');

      // Method 1 (primary): key = 0xFF00, first 2 bytes = mfg_id lower 16 bits, next 4 bytes = pid
      if (mfgIdKey == '8001' && data.contains("1811A080")) {
        // Found target device; update device name
        final deviceName = result.device.name.isNotEmpty
            ? result.device.name
            : result.device.id.toString();
        this.deviceName.value = deviceName;
        RunningLogManager.instance.addLog('  [OK] Target found by PID. Name: $deviceName');
        return true;
      }
    }

    // Fallback: check device name if mfg_id + pid match fails
    // If device name starts with "K11-18", treat as target
    final deviceName = result.device.name.isNotEmpty
        ? result.device.name
        : result.device.id.toString();

    if (deviceName.startsWith('K11-18')) {
      RunningLogManager.instance.addLog('  [OK] Target found by name. Name: $deviceName');
      this.deviceName.value = deviceName;
      return true;
    }

    RunningLogManager.instance.addLog('================================');
    return false;
  }

  /// Connects to the identified target device
  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      _connectedDevice = device;

      // Monitor connection state
      _deviceStateSubscription?.cancel();
      _deviceStateSubscription = device.state.listen((state) {
        _updateConnectionState(state);
      });

      // Connect to device
      await device.connect();
    } catch (e) {
      Get.snackbar('Connection Failed', 'Cannot connect: $e');
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// Updates the connection state and performs post-connect actions
  void _updateConnectionState(BluetoothDeviceState state) {
    RunningLogManager.instance.addLog('Device state: $state');
    switch (state) {
      case BluetoothDeviceState.connected:
        if (isConnected.value) {
          return;
        }
        isConnected.value = true;
        // After connection: init communication + fetch temperature
        _initializeCommunication();
        break;
      case BluetoothDeviceState.disconnected:
        if (!isConnected.value) {
          return;
        }
        isConnected.value = false;

        // Clear sub-mode selection
        currentMode.value = currentMode.value.copyWith(
          mosquitoSubMode: null,
          aromaSubMode: null,
        );

        // Clear gear selection
        for (int i = 0; i < gears.length; i++) {
          gears[i] = gears[i].copyWith(isSelected: false);
        }

        _connectedDevice?.connect();
        // _connectedDevice = null;
        // _bleCommunication?.dispose();
        // _bleCommunication = null;
        // After disconnect, restart scanning
        // _startScanning();
        break;
      case BluetoothDeviceState.connecting:
      case BluetoothDeviceState.disconnecting:
        // Connecting or disconnecting; skip state update
        break;
    }
  }

  /// Initializes BLE communication (service discovery, characteristic setup, notifications)
  Future<void> _initializeCommunication() async {
    if (_connectedDevice == null) return;

    try {
      await Future.delayed(Duration(milliseconds: 1000));
      // Create communication instance
      _bleCommunication = BleCommunication();

      // Initialize communication
      final success = await _bleCommunication!.initialize(_connectedDevice!);
      if (!success) {
        // TODO: Handle init failure
        Get.snackbar('Info', 'Communication init failed');
        return;
      }

      // Notify listener
      _bleCommunication?.responseStream.listen((response) {
        try {
          // if (!response.isSuccess) {
          //   Get.snackbar('Info', 'Data error${response.err}');
          //   return;
          // }

          if (response.cmd == BleCommand.tempLevelGet.value) {
            // Parse temperature (little-endian, 0.1°C units)
            if (response.data.length < 2) {
              return;
            }
            final temperature = response.data[0] | (response.data[1] << 8);
            RunningLogManager.instance.addLog('Temperature: ${temperature / 10}°C');
            // Set mode + sub-mode based on temperature
            _setModeByTemperature(temperature);
          } else if (response.cmd == BleCommand.timeGapGet.value) {
            // Parse timer
            if (response.data.length < 2) {
              return;
            }
            int gearNumber = response.data[0] + 1;
            List<int> timeList = response.data.sublist(1);

            final timeGap = convertLittleEndianBytesToInt(timeList);
            RunningLogManager.instance.addLog('Timer: ${timeGap}s');
            final hours = timeGap ~/ 3600; // Convert seconds to hours
            _updateGearTimer(gearNumber, hours);
            RunningLogManager.instance.addLog('Gear $gearNumber timer updated: ${hours}h');
          } else if (response.cmd == BleCommand.workGet.value) {
            // Parse work mode
            if (response.data.length < 2) {
              return;
            }

            final gearSwitch = response.data[0]; // Gear switch: 0=OFF, 1=ON
            final gearNumber = response.data[1]; // Gear: 0=Green, 1=Yellow, 2=White

            RunningLogManager.instance.addLog('Work mode - switch: $gearSwitch, gear: $gearNumber');

            if (gearSwitch == 1) {
              // Switch ON: select gear (protocol 0,1,2 → app 1,2,3)
              final appGearNumber = gearNumber + 1;
              if (appGearNumber >= 1 && appGearNumber <= 3) {
                selectGear(appGearNumber);
                RunningLogManager.instance.addLog('Gear $appGearNumber selected');
              }
            } else {
              // Switch OFF: deselect all gears
              for (int i = 0; i < gears.length; i++) {
                gears[i] = gears[i].copyWith(isSelected: false);
              }
              RunningLogManager.instance.addLog('All gears deselected');
            }
          }
        } catch (e) {
          // TODO: Handle get temperature error
          Get.snackbar('Error', 'Get temp failed: $e');
        }
      });
      await Future.delayed(Duration(milliseconds: 1000));
      // Fetch current temperature and set mode
      await _getTemperatureAndSetMode();
      await Future.delayed(Duration(milliseconds: 1000));
      // Fetch timer info for all gears
      await _getAllGearsTimer();
      await Future.delayed(Duration(milliseconds: 1000));
      // Fetch current work mode
      await _getWorkMode();
    } catch (e) {
      // TODO: Handle init error
      Get.snackbar('Error', 'Comm init failed: $e');
    }
  }

  // Convert little-endian bytes to 32-bit integer
  int convertLittleEndianBytesToInt(List<int> bytes) {
    int result = 0;
    for (int i = 0; i < bytes.length && i < 4; i++) {
      result |= (bytes[i] & 0xFF) << (8 * i);
    }
    return result;
  }

  Future<void> _getWorkMode() async {
    if (_bleCommunication == null) return;

    try {
      // Fetch work mode
      await _bleCommunication!.getWorkMode();
    } catch (e) {
      Get.snackbar('Error', 'Get work mode failed: $e');
    }
  }

  /// Fetches current temperature and updates mode accordingly
  Future<void> _getTemperatureAndSetMode() async {
    if (_bleCommunication == null) return;

    try {
      // Fetch temperature
      await _bleCommunication!.getTemperature();
    } catch (e) {
      // TODO: Handle get temperature error
      Get.snackbar('Error', 'Get temp failed: $e');
    }
  }

  /// Sets mode and sub-mode based on the current temperature reading
  ///
  /// [temperature] Temperature in 0.1°C units
  ///
  /// Temperature ranges:
  /// - Normal repellent: 1000–1100 (100–110°C)
  /// - Strong repellent: 1100–1200 (110–120°C)
  /// - Refreshing: 800–850 (80–85°C)
  /// - Sleep: 850–900 (85–90°C)
  ///
  /// Note: sub-mode is only set within valid temperature range; otherwise stays null
  void _setModeByTemperature(int temperature) {
    // Temperature is valid; set mode and sub-mode
    if (temperature >= 1000 && temperature <= 1200) {
      // Mosquito mode
      ModeType mode = ModeType.mosquitoRepellent;
      MosquitoSubMode? subMode;

      // Select sub-mode by temperature range
      if (temperature >= 1000 && temperature < 1100) {
        // Normal repellent: 100–110°C
        subMode = MosquitoSubMode.normal;
      } else if (temperature >= 1100 && temperature <= 1200) {
        // Strong repellent: 110–120°C
        subMode = MosquitoSubMode.strong;
      } else {
        // Out of range; keep sub-mode null
        subMode = null;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: subMode,
        aromaSubMode: null,
      );
    } else if (temperature >= 800 && temperature < 900) {
      // Fragrance mode
      ModeType mode = ModeType.aroma;
      AromaSubMode? subMode;

      // Select sub-mode by temperature range
      if (temperature >= 800 && temperature < 850) {
        // Refreshing: 80–85°C
        subMode = AromaSubMode.refreshing;
      } else if (temperature >= 850 && temperature < 900) {
        // Sleep: 85–90°C
        subMode = AromaSubMode.sleep;
      } else {
        // Out of range; keep sub-mode null
        subMode = null;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: null,
        aromaSubMode: subMode,
      );
    } else {
      // Temperature out of valid range; keep sub-mode null
      // If mosquito or aroma mode, keep main mode but clear sub-mode
      if (currentMode.value.currentMode == ModeType.mosquitoRepellent ||
          currentMode.value.currentMode == ModeType.aroma) {
        currentMode.value = ModeModel(
          currentMode: currentMode.value.currentMode,
          mosquitoSubMode: null,
          aromaSubMode: null,
        );
      }
    }
  }

  /// Checks for already-connected target devices and initializes if found
  Future<void> _checkConnectedDevices() async {
    try {
      final connectedDevices = await FlutterBlue.instance.connectedDevices;
      if (connectedDevices.isNotEmpty) {
        // Check if connected device is target
        for (var device in connectedDevices) {
          // Can't get scan results for already-connected devices
          // Identify by device name or other characteristics
          // Temporarily assume connected
          _connectedDevice = device;
          final deviceName =
              device.name.isNotEmpty ? device.name : device.id.toString();
          this.deviceName.value = deviceName;

          // Monitor device state
          _deviceStateSubscription?.cancel();
          _deviceStateSubscription = device.state.listen((state) {
            _updateConnectionState(state);
          });

          // Get current state
          final currentState = await device.state.first;
          // If connected: init communication + fetch temperature
          if (currentState == BluetoothDeviceState.connected) {
            isConnected.value = true;
            await _initializeCommunication();
          } else {
            _updateConnectionState(currentState);
          }
          break;
        }
      }
    } catch (e) {
      // Ignore errors; continue scanning
    }
  }

  /// Manually triggers device connection (user-initiated)
  Future<void> connect() async {
    if (_connectedDevice != null) {
      await _connectToDevice(_connectedDevice!);
    } else {
      // If no device found yet, restart scan
      _startScanning();
    }
  }

  /// Disconnects from the device and cleans up
  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice?.disconnect();
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// Switches the main operating mode (mosquito / fragrance / other)
  ///
  /// Note: only switches the main mode; does NOT send a temperature command
  /// To switch sub-mode with temperature, use switchSubMode instead
  ///
  /// Main mode switch is independent of BLE connection state
  /// Sub-mode is only set via BLE temperature command; main mode switch preserves existing sub-mode
  void switchMode(ModeType mode) {
    // Main mode switch is independent of BLE; switch directly
    // Preserve current sub-mode if set, but clear mismatched sub-modes
    currentMode.value = currentMode.value.copyWith(
      currentMode: mode,
      // Switch to mosquito: keep mosquito sub-mode, clear aroma sub-mode
      mosquitoSubMode: mode == ModeType.mosquitoRepellent
          ? currentMode.value.mosquitoSubMode
          : null,
      // Switch to aroma: keep aroma sub-mode, clear mosquito sub-mode
      aromaSubMode:
          mode == ModeType.aroma ? currentMode.value.aromaSubMode : null,
      // Switch to other: clear all sub-modes
      // (mosquitoSubMode and aromaSubMode are both null in 'other' mode)
    );
  }

  /// Switches sub-mode (normal/strong repellent, refreshing/sleep)
  ///
  /// 4 sub-modes are mutually exclusive; triggers corresponding temperature command
  ///
  /// [subModeType] Sub-mode type: 'normal', 'strong', 'refreshing', 'sleep'
  Future<void> switchSubMode(String subModeType) async {
    // Determine main mode and temperature from sub-mode type
    ModeType newMode;
    MosquitoSubMode? newMosquitoSubMode;
    AromaSubMode? newAromaSubMode;
    int temperature;

    switch (subModeType) {
      case 'normal':
        // Normal repellent: 100–110°C, midpoint 105°C = 1050
        newMode = ModeType.mosquitoRepellent;
        newMosquitoSubMode = MosquitoSubMode.normal;
        newAromaSubMode = null;
        temperature = 1050; // 105.0°C
        break;
      case 'strong':
        // Strong repellent: 110–120°C, midpoint 115°C = 1150
        newMode = ModeType.mosquitoRepellent;
        newMosquitoSubMode = MosquitoSubMode.strong;
        newAromaSubMode = null;
        temperature = 1150; // 115.0°C
        break;
      case 'refreshing':
        // Refreshing: 80–85°C, midpoint 82.5°C = 825
        newMode = ModeType.aroma;
        newMosquitoSubMode = null;
        newAromaSubMode = AromaSubMode.refreshing;
        temperature = 825; // 82.5°C
        break;
      case 'sleep':
        // Sleep: 85–90°C, midpoint 87.5°C = 875
        newMode = ModeType.aroma;
        newMosquitoSubMode = null;
        newAromaSubMode = AromaSubMode.sleep;
        temperature = 875; // 87.5°C
        break;
      default:
        // Invalid sub-mode type; return
        return;
    }

    // Check if same as current mode
    if (currentMode.value.currentMode == newMode &&
        currentMode.value.mosquitoSubMode == newMosquitoSubMode &&
        currentMode.value.aromaSubMode == newAromaSubMode) {
      // Mode unchanged; skip
      RunningLogManager.instance.addLog('Mode unchanged; no action');
      return;
    }

    // Update mode
    // currentMode.value = ModeModel(
    //   currentMode: newMode,
    //   mosquitoSubMode: newMosquitoSubMode,
    //   aromaSubMode: newAromaSubMode,
    // );

    // Send temperature setting command
    if (_bleCommunication != null) {
      try {
        await _bleCommunication!.setTemperature(temperature);
        Future.delayed(Duration(milliseconds: 50), () {
          // Mode updated; refresh local state
          _bleCommunication!.getTemperature();
        });
      } catch (e) {
        // TODO: Handle set temperature error
        Get.snackbar('Error', 'Set temp failed: $e');
      }
    } else {
      Get.snackbar('Error', 'BLE not connected');
    }
  }

  /// Switches mosquito sub-mode (normal/strong)
  ///
  /// @deprecated Use switchSubMode instead
  @Deprecated('Use switchSubMode instead')
  void switchMosquitoSubMode(MosquitoSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.mosquitoRepellent) {
      // Delegate to new unified method
      switchSubMode(subMode == MosquitoSubMode.normal ? 'normal' : 'strong');
    }
  }

  /// Switches fragrance sub-mode (refreshing/sleep)
  ///
  /// @deprecated Use switchSubMode instead
  @Deprecated('Use switchSubMode instead')
  void switchAromaSubMode(AromaSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.aroma) {
      // Delegate to new unified method
      switchSubMode(
          subMode == AromaSubMode.refreshing ? 'refreshing' : 'sleep');
    }
  }

  /// Selects a gear level (local state only)
  void selectGear(int gearNumber) {
    // Deselect all gears
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(isSelected: true);
      } else {
        gears[i] = gears[i].copyWith(isSelected: false);
      }
    }
  }

  /// Selects a gear AND sends work mode setting to the device
  ///
  /// [gearNumber] Gear number (1=Green, 2=Yellow, 3=White)
  ///
  /// Updates local state AND sends work mode command to the device
  Future<void> selectGearAndSetWorkMode(int gearNumber) async {
    // If connected, send work mode to device
    if (_bleCommunication != null && isConnected.value) {
      try {
        // Per protocol: WORK_SET = [1B switch, 1B gear]
        // Switch: 1=ON
        // Gear: app-layer 1,2,3 → protocol 0,1,2
        final gearSwitch = 1; // ON
        final protocolGearNumber = gearNumber - 1; // Convert to protocol-layer numbering

        // Send work mode command
        // Note: setWorkMode params are [mode, gear], but protocol expects [switch, gear]
        // Using gearSwitch as mode, protocolGearNumber as gear
        await _bleCommunication!.setWorkMode(gearSwitch, protocolGearNumber);
        Future.delayed(Duration(milliseconds: 50), () {
          // Gear updated; refresh local state
          _bleCommunication!.getWorkMode();
        });
        RunningLogManager.instance.addLog(
            'Gear $gearNumber selected, work mode sent: switch=$gearSwitch, gear=$protocolGearNumber');
      } catch (e) {
        // TODO: Handle set work mode error
        Get.snackbar('Error', 'Set work mode failed: $e');
      }
    } else {
      Get.snackbar('Error', 'BLE not connected');
    }
  }

  /// Updates the countdown timer for a specific gear
  ///
  /// [gearNumber] Gear number (1=Green, 2=Yellow, 3=White)
  /// [hours] Timer duration in hours
  ///
  /// Updates local state AND sends timer command to the device
  Future<void> updateGearTimer(int gearNumber, int hours) async {
    // Update local state
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }

    // If connected, send timer to device
    if (_bleCommunication != null && isConnected.value) {
      try {
        // Convert app gear number → protocol (1→0, 2→1, 3→2)
        final protocolGearNumber = gearNumber - 1;
        // Convert hours to seconds
        final seconds = hours * 3600;
        // Send timer command
        await _bleCommunication!
            .setTimer(seconds, gearNumber: protocolGearNumber);
        RunningLogManager.instance.addLog('Gear $gearNumber timer sent: ${hours}h (${seconds}s)');
      } catch (e) {
        // TODO: Handle set timer error
        Get.snackbar('Error', 'Set timer failed: $e');
      }
    }
  }

  /// Fetches timer info for all gear levels from the device
  Future<void> _getAllGearsTimer() async {
    if (_bleCommunication == null) return;

    try {
      // TODO: Confirm protocol for per-gear timer queries
      // Option 1: If protocol supports per-gear queries, query sequentially
      // Option 2: If response is 12 bytes (3 gears × 4B), parse all at once
      // Option 3: If timer is global, fetch once

      // Try fetching once; check response data length
      // final testResponse = await _bleCommunication!.getTimer();
      // if (testResponse != null && testResponse.isSuccess) {
      //   if (testResponse.data.length >= 12) {
      //     // Response contains all gear timers; parse at once
      //     _parseAllGearsTimer(testResponse.data);
      //   } else if (testResponse.data.length >= 4) {
      //     // Response is single-gear; query each gear individually
      //     // Fetch Green gear timer (gear 1)
      //     await _getGearTimer(1);
      //
      //     // Pause to avoid flooding BLE commands
      //     await Future.delayed(const Duration(milliseconds: 200));
      //
      //     // Fetch Yellow gear timer (gear 2)
      //     await _getGearTimer(2);
      //
      //     // Pause between queries
      //     await Future.delayed(const Duration(milliseconds: 200));
      //
      //     // Fetch White gear timer (gear 3)
      //     await _getGearTimer(3);
      //   }
      // }
      // Response is single-gear; query each gear individually
      // Fetch Green gear timer (gear 1)
      await _getGearTimer(0);

      // Pause to avoid flooding BLE commands
      await Future.delayed(const Duration(milliseconds: 200));

      // Fetch Yellow gear timer (gear 2)
      await _getGearTimer(1);

      // Pause between queries
      await Future.delayed(const Duration(milliseconds: 200));

      // Fetch White gear timer (gear 3)
      await _getGearTimer(2);
    } catch (e) {
      // TODO: Handle get timer error
      // Silently ignore errors to avoid UX disruption
    }
  }

  /// Parses timer data for all 3 gears from a 12-byte response
  ///
  /// [data] 12-byte array: [Green 4B][Yellow 4B][White 4B]
  void _parseAllGearsTimer(List<int> data) {
    if (data.length < 12) return;

    // Parse Green timer (first 4 bytes)
    final greenSeconds =
        data[0] | (data[1] << 8) | (data[2] << 16) | (data[3] << 24);
    final greenHours = greenSeconds ~/ 3600;
    _updateGearTimer(1, greenHours);

    // Parse Yellow timer (middle 4 bytes)
    final yellowSeconds =
        data[4] | (data[5] << 8) | (data[6] << 16) | (data[7] << 24);
    final yellowHours = yellowSeconds ~/ 3600;
    _updateGearTimer(2, yellowHours);

    // Parse White timer (last 4 bytes)
    final whiteSeconds =
        data[8] | (data[9] << 8) | (data[10] << 16) | (data[11] << 24);
    final whiteHours = whiteSeconds ~/ 3600;
    _updateGearTimer(3, whiteHours);
  }

  /// Updates a gear timer value locally
  ///
  /// [gearNumber] Gear number
  /// [hours] Timer duration in hours
  void _updateGearTimer(int gearNumber, int hours) {
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }
  }

  /// Fetches timer for a specific gear from the device
  ///
  /// [gearNumber] Gear number (1=Green, 2=Yellow, 3=White)
  Future<void> _getGearTimer(int gearNumber) async {
    if (_bleCommunication == null) return;

    try {
      // TODO: Confirm protocol for gear-specific timer queries
      // Option 1: If protocol supports gear param, pass gearNumber
      // Option 2: If response is 12 bytes (3 gears × 4B), parse all
      // Option 3: If timer is global, all gears share one value

      // Current impl: query timer by gear number
      await _bleCommunication!.getTimer(gearNumber: gearNumber);
    } catch (e) {
      // TODO: Handle get timer error
      // Silently ignore errors to avoid repeated popups
    }
  }

  /// Opens the device settings page
  void openSettings() {
    // TODO: Implement settings page navigation
    Get.toNamed('/settings');
  }
}
