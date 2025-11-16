import 'dart:async';
import 'package:flutter_blue/flutter_blue.dart';
import 'package:get/get.dart';
import '../../util/ble_manager.dart';
import '../models/gear_model.dart';
import '../models/mode_model.dart';

/// 设备控制器 - 管理设备连接状态、模式选择和档位控制
class DeviceController extends GetxController {
  // ==================== 设备连接状态 ====================
  /// 设备名称
  final RxString deviceName = 'K11-18-Alpha'.obs;

  /// 是否已连接
  final RxBool isConnected = false.obs;

  /// 当前连接的蓝牙设备
  BluetoothDevice? _connectedDevice;

  /// 扫描结果订阅
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  /// 设备状态订阅
  StreamSubscription<BluetoothDeviceState>? _deviceStateSubscription;

  // ==================== 模式选择 ====================
  /// 当前模式
  final Rx<ModeModel> currentMode = ModeModel(
    currentMode: ModeType.mosquitoRepellent,
    mosquitoSubMode: MosquitoSubMode.normal,
    aromaSubMode: null,
  ).obs;

  // ==================== 档位控制 ====================
  /// 档位列表
  final RxList<GearModel> gears = <GearModel>[
    GearModel(
      number: 1,
      name: '绿档',
      color: 'green',
      timerHours: 8,
      isSelected: true,
    ),
    GearModel(
      number: 2,
      name: '黄档',
      color: 'yellow',
      timerHours: 8,
      isSelected: false,
    ),
    GearModel(
      number: 3,
      name: '白档',
      color: 'white',
      timerHours: 8,
      isSelected: false,
    ),
  ].obs;

  @override
  void onInit() {
    super.onInit();
    _startScanning();
    _checkConnectedDevices();
  }

  @override
  void onClose() {
    _scanSubscription?.cancel();
    _deviceStateSubscription?.cancel();
    super.onClose();
  }

  // ==================== 蓝牙相关方法 ====================

  /// 开始扫描蓝牙设备
  void _startScanning() {
    // 开始扫描
    BleManager.startScan();

    // 监听扫描结果
    _scanSubscription = BleManager.getScanResults().listen((scanResults) {
      for (var result in scanResults) {
        // 检查 manufacturerData 中的 mfg_id
        if (_isTargetDevice(result)) {
          // 找到目标设备，停止扫描并连接
          BleManager.stopScan();
          _connectToDevice(result.device);
          break;
        }
      }
    });
  }

  /// 检查是否是目标设备（mfg_id 以 0xff 开头）
  bool _isTargetDevice(ScanResult result) {
    final manufacturerData = result.advertisementData.manufacturerData;

    if (manufacturerData.isEmpty) {
      return false;
    }

    // 检查每个 manufacturer ID
    for (var mfgId in manufacturerData.keys) {
      // mfg_id 是 16 位整数（0-65535）
      // 检查是否以 0xff 开头：高字节（高8位）应该是 0xFF
      // 即 mfg_id 应该在 0xFF00-0xFFFF 范围内
      final highByte = (mfgId >> 8) & 0xFF;
      if (highByte == 0xFF) {
        // 找到目标设备，更新设备名称
        final deviceName = result.device.name.isNotEmpty
            ? result.device.name
            : result.device.id.toString();
        this.deviceName.value = deviceName;
        return true;
      }
    }

    return false;
  }

  /// 连接到设备
  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      _connectedDevice = device;

      // 监听设备连接状态
      _deviceStateSubscription?.cancel();
      _deviceStateSubscription = device.state.listen((state) {
        _updateConnectionState(state);
      });

      // 连接设备
      await BleManager.connect(device);
    } catch (e) {
      Get.snackbar('连接失败', '无法连接到设备: $e');
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// 更新连接状态
  void _updateConnectionState(BluetoothDeviceState state) {
    switch (state) {
      case BluetoothDeviceState.connected:
        isConnected.value = true;
        break;
      case BluetoothDeviceState.disconnected:
        isConnected.value = false;
        _connectedDevice = null;
        // 断开后重新开始扫描
        _startScanning();
        break;
      case BluetoothDeviceState.connecting:
      case BluetoothDeviceState.disconnecting:
        // 连接中或断开中，不更新状态
        break;
    }
  }

  /// 检查已连接的设备
  Future<void> _checkConnectedDevices() async {
    try {
      final connectedDevices = await BleManager.getConnectedDevices();
      if (connectedDevices.isNotEmpty) {
        // 检查已连接的设备是否是目标设备
        for (var device in connectedDevices) {
          // 对于已连接的设备，无法直接获取扫描结果
          // 这里可以根据设备名称或其他特征判断
          // 暂时先设置为已连接状态
          _connectedDevice = device;
          final deviceName =
              device.name.isNotEmpty ? device.name : device.id.toString();
          this.deviceName.value = deviceName;

          // 监听设备状态
          _deviceStateSubscription?.cancel();
          _deviceStateSubscription = device.state.listen((state) {
            _updateConnectionState(state);
          });

          // 获取当前状态
          final currentState = await device.state.first;
          _updateConnectionState(currentState);
          break;
        }
      }
    } catch (e) {
      // 忽略错误，继续扫描
    }
  }

  /// 连接设备（手动触发）
  Future<void> connect() async {
    if (_connectedDevice != null) {
      await _connectToDevice(_connectedDevice!);
    } else {
      // 如果没有已找到的设备，重新开始扫描
      _startScanning();
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await BleManager.disconnect(_connectedDevice!);
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// 切换模式（驱蚊模式/香氛模式）
  void switchMode(ModeType mode) {
    currentMode.value = currentMode.value.copyWith(
      currentMode: mode,
      // 切换到驱蚊模式时，保留或设置驱蚊子模式，清除香氛子模式
      mosquitoSubMode: mode == ModeType.mosquitoRepellent
          ? currentMode.value.mosquitoSubMode ?? MosquitoSubMode.normal
          : null,
      // 切换到香氛模式时，保留或设置香氛子模式，清除驱蚊子模式
      aromaSubMode: mode == ModeType.aroma
          ? currentMode.value.aromaSubMode ?? AromaSubMode.refreshing
          : null,
    );
  }

  /// 切换驱蚊子模式（正常驱蚊/强力驱蚊）
  void switchMosquitoSubMode(MosquitoSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.mosquitoRepellent) {
      currentMode.value = currentMode.value.copyWith(
        mosquitoSubMode: subMode,
      );
    }
  }

  /// 切换香氛子模式（提神/安眠）
  void switchAromaSubMode(AromaSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.aroma) {
      currentMode.value = currentMode.value.copyWith(
        aromaSubMode: subMode,
      );
    }
  }

  /// 选择档位
  void selectGear(int gearNumber) {
    // 取消所有档位的选中状态
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(isSelected: true);
      } else {
        gears[i] = gears[i].copyWith(isSelected: false);
      }
    }
  }

  /// 修改档位定时
  void updateGearTimer(int gearNumber, int hours) {
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }
  }

  /// 打开设置页面
  void openSettings() {
    // TODO: 实现设置页面导航
    Get.snackbar('提示', '设置功能待开发');
  }
}
