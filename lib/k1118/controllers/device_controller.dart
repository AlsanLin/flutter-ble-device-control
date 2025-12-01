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

/// 设备控制器 - 管理设备连接状态、模式选择和档位控制
class DeviceController extends GetxController {
  // ==================== 设备连接状态 ====================
  /// 设备名称
  final RxString deviceName = 'UNKNOW'.obs;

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
  /// 子模式默认为 null（不选中），只有通过蓝牙温度指令才能设置子模式
  final Rx<ModeModel> currentMode = ModeModel(
    currentMode: ModeType.mosquitoRepellent,
    mosquitoSubMode: null,
    aromaSubMode: null,
  ).obs;

  // ==================== 档位控制 ====================
  /// 档位列表
  final RxList<GearModel> gears = <GearModel>[
    GearModel(
      number: 1,
      name: '绿档',
      color: 'green',
      timerHours: 1,
      isSelected: false,
    ),
    GearModel(
      number: 2,
      name: '黄档',
      color: 'yellow',
      timerHours: 9,
      isSelected: false,
    ),
    GearModel(
      number: 3,
      name: '白档',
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

  // ==================== 蓝牙相关方法 ====================

  /// 开始扫描蓝牙设备
  void _startScanning() {
    // 开始扫描
    FlutterBlue.instance.startScan();

    // 监听扫描结果
    _scanSubscription =
        FlutterBlue.instance.scanResults.listen((scanResults) async {
      for (var result in scanResults) {
        // 检查 manufacturerData 中的 mfg_id
        if (_isTargetDevice(result)) {
          // 找到目标设备，停止扫描并连接
          FlutterBlue.instance.stopScan();
          await Future.delayed(Duration(milliseconds: 2000));
          _connectToDevice(result.device);
          break;
        }
      }
    });
  }

  /// 检查是否是目标设备
  ///
  /// 目标设备条件：
  /// - mfg_id = 0xFF008001（32位）
  /// - pid = 0x80a01118（32位）
  ///
  /// 根据协议文档，广播数据结构（packed，无填充）：
  /// ```c
  /// #define MFG_CODE  0xFF008001
  /// #define PID       0x80a01118
  /// typedef struct {
  ///     uint32_t mfg_id;   // 0xFF008001 (小端序: 01 80 00 FF)
  ///     uint32_t pid;      // 0x80a01118 (小端序: 18 11 A0 80)
  ///     uint8_t mac[6];    // MAC地址 (6字节)
  /// } __attribute__((packed, aligned(1))) adv_mfg_t;
  /// ```
  ///
  /// 在 BLE 广播中，manufacturerData 的 key 是 16 位 manufacturer ID。
  /// 对于 32 位的 mfg_id (0xFF008001)：
  /// - key 通常是 mfg_id 的高 16 位：0xFF00
  /// - value 的前 2 字节是 mfg_id 的低 16 位：0x8001 (小端序: 01 80)
  /// - value 接下来 4 字节是 pid：0x80a01118 (小端序: 18 11 A0 80)
  /// - value 最后 6 字节是 MAC 地址
  ///
  /// 所以完整的数据格式应该是：
  /// - key: 0xFF00
  /// - value: [0x01, 0x80, 0x18, 0x11, 0xA0, 0x80, ...MAC地址...]
  ///           └─mfg_id低16位─┘ └───────pid 4字节──────┘ └─MAC 6字节─┘
  bool _isTargetDevice(ScanResult result) {
    final manufacturerData = result.advertisementData.manufacturerData;

    if (manufacturerData.isEmpty) {
      return false;
    }

    // 打印所有广播数据
    RunningLogManager.instance.addLog('========== 扫描到设备 ==========');
    RunningLogManager.instance.addLog(
        '设备名称: ${result.device.name.isEmpty ? result.device.id.toString() : result.device.name}');
    RunningLogManager.instance.addLog('设备ID: ${result.device.id}');
    RunningLogManager.instance.addLog('RSSI: ${result.rssi}');
    RunningLogManager.instance.addLog('Manufacturer Data:');

    // 遍历所有 manufacturerData
    for (var entry in manufacturerData.entries) {
      final mfgIdKey = entry.key.toRadixString(16).toUpperCase(); // 16位 key
      final data = entry.value
          .map((b) => b.toRadixString(16).toUpperCase())
          .join(''); // 数据字节数组

      RunningLogManager.instance.addLog('  key: ${mfgIdKey}');
      RunningLogManager.instance.addLog('  value:${data}');

      // 方案1（主要方案）：key 是 0xFF00，数据前2字节是 mfg_id 的低16位，接下来4字节是 pid
      if (mfgIdKey == '8001' && data.contains("1811A080")) {
        // 找到目标设备，更新设备名称
        final deviceName = result.device.name.isNotEmpty
            ? result.device.name
            : result.device.id.toString();
        this.deviceName.value = deviceName;
        RunningLogManager.instance.addLog('  ✓ 通过pid找到目标设备！设备名称: $deviceName');
        return true;
      }
    }

    // 如果通过 mfg_id 和 pid 找不到目标设备，则检查设备名称
    // 如果设备名称以 "K11-18" 开头，也认为该设备是目标设备
    final deviceName = result.device.name.isNotEmpty
        ? result.device.name
        : result.device.id.toString();

    if (deviceName.startsWith('K11-18')) {
      RunningLogManager.instance.addLog('  ✓ 通过设备名称找到目标设备！设备名称: $deviceName');
      this.deviceName.value = deviceName;
      return true;
    }

    RunningLogManager.instance.addLog('================================');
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
      await device.connect();
    } catch (e) {
      Get.snackbar('连接失败', '无法连接到设备: $e');
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// 更新连接状态
  void _updateConnectionState(BluetoothDeviceState state) {
    RunningLogManager.instance.addLog('设备连接状态: $state');
    switch (state) {
      case BluetoothDeviceState.connected:
        if (isConnected.value) {
          return;
        }
        isConnected.value = true;
        // 连接成功后初始化通信并获取温度
        _initializeCommunication();
        break;
      case BluetoothDeviceState.disconnected:
        if (!isConnected.value) {
          return;
        }
        isConnected.value = false;

        // 清除子模式选中状态
        currentMode.value = currentMode.value.copyWith(
          mosquitoSubMode: null,
          aromaSubMode: null,
        );

        // 清除档位选中状态
        for (int i = 0; i < gears.length; i++) {
          gears[i] = gears[i].copyWith(isSelected: false);
        }

        _connectedDevice?.connect();
        // _connectedDevice = null;
        // _bleCommunication?.dispose();
        // _bleCommunication = null;
        // // 断开后重新开始扫描
        // _startScanning();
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
      await Future.delayed(Duration(milliseconds: 1000));
      // 创建通信实例
      _bleCommunication = BleCommunication();

      // 初始化通信
      final success = await _bleCommunication!.initialize(_connectedDevice!);
      if (!success) {
        // TODO: 处理初始化失败
        Get.snackbar('提示', '通信初始化失败');
        return;
      }

      //notify通知
      _bleCommunication?.responseStream.listen((response) {
        try {
          // if (!response.isSuccess) {
          //   Get.snackbar('提示', '数据错误${response.err}');
          //   return;
          // }

          if (response.cmd == BleCommand.tempLevelGet.value) {
            // 解析温度值（小端序，单位：0.1°C）
            if (response.data.length < 2) {
              return;
            }
            final temperature = response.data[0] | (response.data[1] << 8);
            RunningLogManager.instance.addLog('当前温度: ${temperature / 10}°C');
            // 根据温度设置模式和子模式
            _setModeByTemperature(temperature);
          } else if (response.cmd == BleCommand.timeGapGet.value) {
            // 解析定时
            if (response.data.length < 2) {
              return;
            }
            int gearNumber = response.data[0] + 1;
            List<int> timeList = response.data.sublist(1);

            final timeGap = convertLittleEndianBytesToInt(timeList);
            RunningLogManager.instance.addLog('当前定时: ${timeGap}秒');
            final hours = timeGap ~/ 3600; // 将秒数转换为小时数
            _updateGearTimer(gearNumber, hours);
            RunningLogManager.instance.addLog('档位$gearNumber定时已更新: ${hours}小时');
          } else if (response.cmd == BleCommand.workGet.value) {
            // 解析工作模式
            if (response.data.length < 2) {
              return;
            }

            final gearSwitch = response.data[0]; // 档位开关：0=关，1=开
            final gearNumber = response.data[1]; // 档位：0=绿档，1=黄档，2=白档

            RunningLogManager.instance.addLog('工作模式 - 档位开关: $gearSwitch, 档位: $gearNumber');

            if (gearSwitch == 1) {
              // 开关为开，选中对应的档位（协议层0,1,2转换为应用层1,2,3）
              final appGearNumber = gearNumber + 1;
              if (appGearNumber >= 1 && appGearNumber <= 3) {
                selectGear(appGearNumber);
                RunningLogManager.instance.addLog('档位$appGearNumber已选中');
              }
            } else {
              // 开关为关，取消所有档位的选中状态
              for (int i = 0; i < gears.length; i++) {
                gears[i] = gears[i].copyWith(isSelected: false);
              }
              RunningLogManager.instance.addLog('所有档位已取消选中');
            }
          }
        } catch (e) {
          // TODO: 处理获取温度异常
          Get.snackbar('错误', '获取温度异常: $e');
        }
      });
      await Future.delayed(Duration(milliseconds: 1000));
      // 获取当前温度并设置模式
      await _getTemperatureAndSetMode();
      await Future.delayed(Duration(milliseconds: 1000));
      // 获取所有档位的定时信息
      await _getAllGearsTimer();
      await Future.delayed(Duration(milliseconds: 1000));
      // 获取当前工作模式
      await _getWorkMode();
    } catch (e) {
      // TODO: 处理初始化错误
      Get.snackbar('错误', '通信初始化异常: $e');
    }
  }

  // 将小端模式的字节列表转换为32位整数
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
      // 获取工作模式
      await _bleCommunication!.getWorkMode();
    } catch (e) {
      Get.snackbar('错误', '获取工作模式异常: $e');
    }
  }

  /// 获取温度并根据温度设置模式
  Future<void> _getTemperatureAndSetMode() async {
    if (_bleCommunication == null) return;

    try {
      // 获取温度
      await _bleCommunication!.getTemperature();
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
  ///
  /// 注意：只有温度在有效范围内时才会设置子模式，否则子模式保持为 null（不选中）
  void _setModeByTemperature(int temperature) {
    // 温度在有效范围内时，根据温度设置模式和子模式
    if (temperature >= 1000 && temperature <= 1200) {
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
        // 超出范围，不设置子模式（保持 null）
        subMode = null;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: subMode,
        aromaSubMode: null,
      );
    } else if (temperature >= 800 && temperature < 900) {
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
        // 超出范围，不设置子模式（保持 null）
        subMode = null;
      }

      currentMode.value = ModeModel(
        currentMode: mode,
        mosquitoSubMode: null,
        aromaSubMode: subMode,
      );
    } else {
      // 温度不在有效范围内，不设置子模式（保持 null）
      // 如果当前模式是驱蚊或香氛模式，保持主模式但清除子模式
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

  /// 检查已连接的设备
  Future<void> _checkConnectedDevices() async {
    try {
      final connectedDevices = await FlutterBlue.instance.connectedDevices;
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
      await _connectedDevice?.disconnect();
      _connectedDevice = null;
      isConnected.value = false;
    }
  }

  /// 切换模式（驱蚊模式/香氛模式/其他模式）
  ///
  /// 注意：此方法仅切换主模式，不会发送温度设置指令
  /// 如需切换子模式并设置温度，请使用 switchSubMode 方法
  ///
  /// 主模式切换与蓝牙连接状态无关，可以直接切换
  /// 子模式只能通过蓝牙温度指令来设置，切换主模式时不清除子模式（如果已通过温度设置）
  void switchMode(ModeType mode) {
    // 主模式切换不受蓝牙连接限制，可以直接切换
    // 切换主模式时，保留当前子模式（如果已通过温度设置），但需要根据主模式类型清除不匹配的子模式
    currentMode.value = currentMode.value.copyWith(
      currentMode: mode,
      // 切换到驱蚊模式时，保留驱蚊子模式（如果已设置），清除香氛子模式
      mosquitoSubMode: mode == ModeType.mosquitoRepellent
          ? currentMode.value.mosquitoSubMode
          : null,
      // 切换到香氛模式时，保留香氛子模式（如果已设置），清除驱蚊子模式
      aromaSubMode:
          mode == ModeType.aroma ? currentMode.value.aromaSubMode : null,
      // 切换到其他模式时，清除所有子模式
      // （mosquitoSubMode 和 aromaSubMode 在 other 模式下都为 null）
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
      RunningLogManager.instance.addLog('模式未改变，不执行操作');
      return;
    }

    // // 更新模式
    // currentMode.value = ModeModel(
    //   currentMode: newMode,
    //   mosquitoSubMode: newMosquitoSubMode,
    //   aromaSubMode: newAromaSubMode,
    // );

    // 发送温度设置指令
    if (_bleCommunication != null) {
      try {
        await _bleCommunication!.setTemperature(temperature);
        Future.delayed(Duration(milliseconds: 50), () {
          // 模式已更新，更新模式
          _bleCommunication!.getTemperature();
        });
      } catch (e) {
        // TODO: 处理设置温度异常
        Get.snackbar('错误', '设置温度异常: $e');
      }
    } else {
      Get.snackbar('错误', '蓝牙未连接');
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

  /// 选择档位并发送工作模式设置
  ///
  /// [gearNumber] 档位编号（1=绿档, 2=黄档, 3=白档）
  ///
  /// 该方法会同时更新本地状态和发送工作模式设置到设备
  Future<void> selectGearAndSetWorkMode(int gearNumber) async {
    // 如果已连接设备，发送工作模式设置到设备
    if (_bleCommunication != null && isConnected.value) {
      try {
        // 根据协议文档，WORK_SET数据格式：[1B开关, 1B档位]
        // 开关：1=开
        // 档位：将应用层编号（1,2,3）转换为协议层编号（0,1,2）
        final gearSwitch = 1; // 开
        final protocolGearNumber = gearNumber - 1; // 转换为协议层编号

        // 发送工作模式设置命令
        // 注意：setWorkMode的参数是[mode, gear]，但根据协议文档应该是[开关, 档位]
        // 这里使用gearSwitch作为mode，protocolGearNumber作为gear
        await _bleCommunication!.setWorkMode(gearSwitch, protocolGearNumber);
        Future.delayed(Duration(milliseconds: 50), () {
          // 档位已更新，更新本地状态
          _bleCommunication!.getWorkMode();
        });
        RunningLogManager.instance.addLog(
            '档位$gearNumber已选中并发送工作模式设置: 开关=$gearSwitch, 档位=$protocolGearNumber');
      } catch (e) {
        // TODO: 处理设置工作模式异常
        Get.snackbar('错误', '设置工作模式失败: $e');
      }
    } else {
      Get.snackbar('错误', '蓝牙未连接');
    }
  }

  /// 修改档位定时
  ///
  /// [gearNumber] 档位编号（1=绿档, 2=黄档, 3=白档）
  /// [hours] 定时小时数
  ///
  /// 该方法会同时更新本地状态和发送到设备
  Future<void> updateGearTimer(int gearNumber, int hours) async {
    // 更新本地状态
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }

    // 如果已连接设备，发送定时设置到设备
    if (_bleCommunication != null && isConnected.value) {
      try {
        // 将档位编号转换为协议层编号（1->0, 2->1, 3->2）
        final protocolGearNumber = gearNumber - 1;
        // 将小时转换为秒
        final seconds = hours * 3600;
        // 发送定时设置命令
        await _bleCommunication!
            .setTimer(seconds, gearNumber: protocolGearNumber);
        RunningLogManager.instance.addLog('档位$gearNumber定时已发送到设备: ${hours}小时 (${seconds}秒)');
      } catch (e) {
        // TODO: 处理设置定时异常
        Get.snackbar('错误', '设置定时失败: $e');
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
      // final testResponse = await _bleCommunication!.getTimer();
      // if (testResponse != null && testResponse.isSuccess) {
      //   if (testResponse.data.length >= 12) {
      //     // 返回数据包含所有档位的定时，一次性解析
      //     _parseAllGearsTimer(testResponse.data);
      //   } else if (testResponse.data.length >= 4) {
      //     // 返回单个档位的定时，需要依次获取每个档位
      //     // 获取绿档定时（档位1）
      //     await _getGearTimer(1);
      //
      //     // 等待一段时间，避免命令发送过快
      //     await Future.delayed(const Duration(milliseconds: 200));
      //
      //     // 获取黄档定时（档位2）
      //     await _getGearTimer(2);
      //
      //     // 等待一段时间
      //     await Future.delayed(const Duration(milliseconds: 200));
      //
      //     // 获取白档定时（档位3）
      //     await _getGearTimer(3);
      //   }
      // }
      // 返回单个档位的定时，需要依次获取每个档位
      // 获取绿档定时（档位1）
      await _getGearTimer(0);

      // 等待一段时间，避免命令发送过快
      await Future.delayed(const Duration(milliseconds: 200));

      // 获取黄档定时（档位2）
      await _getGearTimer(1);

      // 等待一段时间
      await Future.delayed(const Duration(milliseconds: 200));

      // 获取白档定时（档位3）
      await _getGearTimer(2);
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
      await _bleCommunication!.getTimer(gearNumber: gearNumber);
    } catch (e) {
      // TODO: 处理获取定时异常
      // 不显示错误提示，避免多次弹窗
    }
  }

  /// 打开设置页面
  void openSettings() {
    // TODO: 实现设置页面导航
    Get.toNamed('/settings');
  }
}
