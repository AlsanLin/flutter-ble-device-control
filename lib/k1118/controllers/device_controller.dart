import 'dart:async';
import 'package:flutter_blue/flutter_blue.dart';
import 'package:get/get.dart';
import '../../util/ble_manager.dart';
import '../models/gear_model.dart';
import '../models/mode_model.dart';
import '../protocol/ble_communication.dart';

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

  /// 蓝牙通信实例
  BleCommunication? _bleCommunication;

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
    _bleCommunication?.dispose();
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
        // 连接成功后初始化通信并获取温度
        _initializeCommunication();
        break;
      case BluetoothDeviceState.disconnected:
        isConnected.value = false;
        _connectedDevice = null;
        _bleCommunication?.dispose();
        _bleCommunication = null;
        // 断开后重新开始扫描
        _startScanning();
        break;
      case BluetoothDeviceState.connecting:
      case BluetoothDeviceState.disconnecting:
        // 连接中或断开中，不更新状态
        break;
    }
  }

  /// 初始化蓝牙通信
  Future<void> _initializeCommunication() async {
    if (_connectedDevice == null) return;

    try {
      // 创建通信实例
      _bleCommunication = BleCommunication();

      // 初始化通信
      final success = await _bleCommunication!.initialize(_connectedDevice!);
      if (!success) {
        // TODO: 处理初始化失败
        Get.snackbar('提示', '通信初始化失败');
        return;
      }

      // 获取当前温度并设置模式
      await _getTemperatureAndSetMode();

      // 获取所有档位的定时信息
      await _getAllGearsTimer();
    } catch (e) {
      // TODO: 处理初始化错误
      Get.snackbar('错误', '通信初始化异常: $e');
    }
  }

  /// 获取温度并根据温度设置模式
  Future<void> _getTemperatureAndSetMode() async {
    if (_bleCommunication == null) return;

    try {
      // 获取温度
      final response = await _bleCommunication!.getTemperature();
      if (response == null || !response.isSuccess) {
        // TODO: 处理获取温度失败
        Get.snackbar('提示', '获取温度失败');
        return;
      }

      // 解析温度值（小端序，单位：0.1°C）
      if (response.data.length < 2) {
        return;
      }
      final temperature = response.data[0] | (response.data[1] << 8);

      // 根据温度设置模式和子模式
      _setModeByTemperature(temperature);
    } catch (e) {
      // TODO: 处理获取温度异常
      Get.snackbar('错误', '获取温度异常: $e');
    }
  }

  /// 根据温度设置模式和子模式
  ///
  /// [temperature] 温度值（单位：0.1°C）
  ///
  /// 温度范围：
  /// - 正常驱蚊：1000-1100 (100-110°C)
  /// - 强力驱蚊：1100-1200 (110-120°C)
  /// - 提神：800-850 (80-85°C)
  /// - 安眠：850-900 (85-90°C)
  void _setModeByTemperature(int temperature) {
    // 温度大于100度(1000)时，选择驱蚊模式，否则选择香氛模式
    if (temperature >= 1000) {
      // 驱蚊模式
      ModeType mode = ModeType.mosquitoRepellent;
      MosquitoSubMode? subMode;

      // 根据温度范围选择子模式
      if (temperature >= 1000 && temperature < 1100) {
        // 正常驱蚊：100-110°C
        subMode = MosquitoSubMode.normal;
      } else if (temperature >= 1100 && temperature <= 1200) {
        // 强力驱蚊：110-120°C
        subMode = MosquitoSubMode.strong;
      } else {
        // 超出范围，默认正常驱蚊
        subMode = MosquitoSubMode.normal;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: subMode,
        aromaSubMode: null,
      );
    } else {
      // 香氛模式
      ModeType mode = ModeType.aroma;
      AromaSubMode? subMode;

      // 根据温度范围选择子模式
      if (temperature >= 800 && temperature < 850) {
        // 提神：80-85°C
        subMode = AromaSubMode.refreshing;
      } else if (temperature >= 850 && temperature < 900) {
        // 安眠：85-90°C
        subMode = AromaSubMode.sleep;
      } else {
        // 超出范围，默认提神
        subMode = AromaSubMode.refreshing;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: null,
        aromaSubMode: subMode,
      );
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
          // 如果已连接，初始化通信并获取温度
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
  ///
  /// 注意：此方法仅切换主模式，不会发送温度设置指令
  /// 如需切换子模式并设置温度，请使用 switchSubMode 方法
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

  /// 切换子模式（正常驱蚊/强力驱蚊/提神/安眠）
  ///
  /// 4个模式互斥，切换时会自动发送对应的温度设置指令
  ///
  /// [subModeType] 子模式类型：'normal'=正常驱蚊, 'strong'=强力驱蚊, 'refreshing'=提神, 'sleep'=安眠
  Future<void> switchSubMode(String subModeType) async {
    // 根据子模式类型确定模式和温度值
    ModeType newMode;
    MosquitoSubMode? newMosquitoSubMode;
    AromaSubMode? newAromaSubMode;
    int temperature;

    switch (subModeType) {
      case 'normal':
        // 正常驱蚊：100-110°C，取中间值 105°C = 1050
        newMode = ModeType.mosquitoRepellent;
        newMosquitoSubMode = MosquitoSubMode.normal;
        newAromaSubMode = null;
        temperature = 1050; // 105.0°C
        break;
      case 'strong':
        // 强力驱蚊：110-120°C，取中间值 115°C = 1150
        newMode = ModeType.mosquitoRepellent;
        newMosquitoSubMode = MosquitoSubMode.strong;
        newAromaSubMode = null;
        temperature = 1150; // 115.0°C
        break;
      case 'refreshing':
        // 提神：80-85°C，取中间值 82.5°C = 825
        newMode = ModeType.aroma;
        newMosquitoSubMode = null;
        newAromaSubMode = AromaSubMode.refreshing;
        temperature = 825; // 82.5°C
        break;
      case 'sleep':
        // 安眠：85-90°C，取中间值 87.5°C = 875
        newMode = ModeType.aroma;
        newMosquitoSubMode = null;
        newAromaSubMode = AromaSubMode.sleep;
        temperature = 875; // 87.5°C
        break;
      default:
        // 无效的模式类型，直接返回
        return;
    }

    // 检查是否与当前模式相同
    if (currentMode.value.currentMode == newMode &&
        currentMode.value.mosquitoSubMode == newMosquitoSubMode &&
        currentMode.value.aromaSubMode == newAromaSubMode) {
      // 模式未改变，不执行操作
      return;
    }

    // 更新模式
    currentMode.value = ModeModel(
      currentMode: newMode,
      mosquitoSubMode: newMosquitoSubMode,
      aromaSubMode: newAromaSubMode,
    );

    // 发送温度设置指令
    if (_bleCommunication != null) {
      try {
        final response = await _bleCommunication!.setTemperature(temperature);
        if (response == null || !response.isSuccess) {
          // TODO: 处理设置温度失败
          Get.snackbar('提示', '设置温度失败');
        }
      } catch (e) {
        // TODO: 处理设置温度异常
        Get.snackbar('错误', '设置温度异常: $e');
      }
    }
  }

  /// 切换驱蚊子模式（正常驱蚊/强力驱蚊）
  ///
  /// 已废弃，请使用 switchSubMode 方法
  @Deprecated('请使用 switchSubMode 方法')
  void switchMosquitoSubMode(MosquitoSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.mosquitoRepellent) {
      // 使用新的统一方法
      switchSubMode(subMode == MosquitoSubMode.normal ? 'normal' : 'strong');
    }
  }

  /// 切换香氛子模式（提神/安眠）
  ///
  /// 已废弃，请使用 switchSubMode 方法
  @Deprecated('请使用 switchSubMode 方法')
  void switchAromaSubMode(AromaSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.aroma) {
      // 使用新的统一方法
      switchSubMode(
          subMode == AromaSubMode.refreshing ? 'refreshing' : 'sleep');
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

  /// 获取所有档位的定时信息
  Future<void> _getAllGearsTimer() async {
    if (_bleCommunication == null) return;

    try {
      // TODO: 根据实际协议确认如何获取不同档位的定时
      // 方案1：如果协议支持通过数据指定档位，依次获取每个档位的定时
      // 方案2：如果返回数据包含所有档位定时（12字节），一次获取并解析
      // 方案3：如果定时是全局的，获取一次即可

      // 先尝试获取一次，检查返回数据长度
      final testResponse = await _bleCommunication!.getTimer();
      if (testResponse != null && testResponse.isSuccess) {
        if (testResponse.data.length >= 12) {
          // 返回数据包含所有档位的定时，一次性解析
          _parseAllGearsTimer(testResponse.data);
        } else if (testResponse.data.length >= 4) {
          // 返回单个档位的定时，需要依次获取每个档位
          // 获取绿档定时（档位1）
          await _getGearTimer(1);

          // 等待一段时间，避免命令发送过快
          await Future.delayed(const Duration(milliseconds: 200));

          // 获取黄档定时（档位2）
          await _getGearTimer(2);

          // 等待一段时间
          await Future.delayed(const Duration(milliseconds: 200));

          // 获取白档定时（档位3）
          await _getGearTimer(3);
        }
      }
    } catch (e) {
      // TODO: 处理获取定时异常
      // 不显示错误提示，避免干扰用户
    }
  }

  /// 解析所有档位的定时数据
  ///
  /// [data] 包含所有档位定时的数据（12字节：[绿档4字节][黄档4字节][白档4字节]）
  void _parseAllGearsTimer(List<int> data) {
    if (data.length < 12) return;

    // 解析绿档定时（前4字节）
    final greenSeconds =
        data[0] | (data[1] << 8) | (data[2] << 16) | (data[3] << 24);
    final greenHours = greenSeconds ~/ 3600;
    _updateGearTimer(1, greenHours);

    // 解析黄档定时（中间4字节）
    final yellowSeconds =
        data[4] | (data[5] << 8) | (data[6] << 16) | (data[7] << 24);
    final yellowHours = yellowSeconds ~/ 3600;
    _updateGearTimer(2, yellowHours);

    // 解析白档定时（后4字节）
    final whiteSeconds =
        data[8] | (data[9] << 8) | (data[10] << 16) | (data[11] << 24);
    final whiteHours = whiteSeconds ~/ 3600;
    _updateGearTimer(3, whiteHours);
  }

  /// 更新档位定时
  ///
  /// [gearNumber] 档位编号
  /// [hours] 定时小时数
  void _updateGearTimer(int gearNumber, int hours) {
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }
  }

  /// 获取指定档位的定时信息
  ///
  /// [gearNumber] 档位编号（1=绿档, 2=黄档, 3=白档）
  Future<void> _getGearTimer(int gearNumber) async {
    if (_bleCommunication == null) return;

    try {
      // TODO: 根据实际协议确认如何指定档位
      // 方案1：如果协议支持在获取定时命令中指定档位，通过gearNumber参数传递
      // 方案2：如果返回的数据包含所有档位的定时（12字节：3个档位×4字节），需要解析
      // 方案3：如果定时是全局的，所有档位共享一个定时值

      // 当前实现：假设可以通过档位编号获取对应档位的定时
      final response =
          await _bleCommunication!.getTimer(gearNumber: gearNumber);
      if (response == null || !response.isSuccess) {
        // TODO: 处理获取定时失败
        return;
      }

      // 解析定时值
      // TODO: 确认返回数据格式
      // 如果返回单个档位的定时：4字节（秒）
      // 如果返回所有档位的定时：12字节（3个档位×4字节），需要根据gearNumber解析对应位置

      if (response.data.length >= 4) {
        // 解析定时值（小端序，单位：秒）
        final seconds = response.data[0] |
            (response.data[1] << 8) |
            (response.data[2] << 16) |
            (response.data[3] << 24);

        // 转换为小时
        final hours = seconds ~/ 3600;

        // 更新对应档位的定时
        for (int i = 0; i < gears.length; i++) {
          if (gears[i].number == gearNumber) {
            gears[i] = gears[i].copyWith(timerHours: hours);
            break;
          }
        }
      } else if (response.data.length >= 12) {
        // TODO: 如果返回所有档位的定时数据（12字节）
        // 假设格式：[绿档4字节][黄档4字节][白档4字节]
        final gearIndex = gearNumber - 1; // 转换为索引（0, 1, 2）
        final offset = gearIndex * 4;

        if (offset + 4 <= response.data.length) {
          final seconds = response.data[offset] |
              (response.data[offset + 1] << 8) |
              (response.data[offset + 2] << 16) |
              (response.data[offset + 3] << 24);

          final hours = seconds ~/ 3600;

          for (int i = 0; i < gears.length; i++) {
            if (gears[i].number == gearNumber) {
              gears[i] = gears[i].copyWith(timerHours: hours);
              break;
            }
          }
        }
      }
    } catch (e) {
      // TODO: 处理获取定时异常
      // 不显示错误提示，避免多次弹窗
    }
  }

  /// 打开设置页面
  void openSettings() {
    // TODO: 实现设置页面导航
    Get.snackbar('提示', '设置功能待开发');
  }
}
