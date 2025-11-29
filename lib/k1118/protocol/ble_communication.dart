import 'dart:async';
import 'package:flutter_blue/flutter_blue.dart';
import '../../realmega/running_log_manager.dart';
import '../../util/ble_manager.dart';
import 'ble_protocol.dart';

/// BLE 通信管理类
///
/// 负责与蓝牙设备进行通信，包括发送命令和接收通知
class BleCommunication {
  /// 当前连接的蓝牙设备
  /// TODO: 保留用于后续扩展，如检查设备状态、重新连接等
  // ignore: unused_field
  BluetoothDevice? _device;

  /// Service
  /// TODO: 保留用于后续扩展，如重新发现服务等
  // ignore: unused_field
  BluetoothService? _service;

  /// Write Characteristic
  BluetoothCharacteristic? _writeCharacteristic;

  /// Notify Characteristic
  BluetoothCharacteristic? _notifyCharacteristic;

  /// 通知数据流订阅
  StreamSubscription<List<int>>? _notifySubscription;

  /// 回复数据流控制器
  final Map<int, Completer<BleResponse>> _responseCompleters = {};

  /// 回复数据流
  final StreamController<BleResponse> _responseController =
      StreamController<BleResponse>.broadcast();

  /// 初始化通信
  ///
  /// [device] 已连接的蓝牙设备
  ///
  /// 返回是否初始化成功
  Future<bool> initialize(BluetoothDevice device) async {
    try {
      _device = device;

      // 发现服务
      final services = await BleManager.discoverServices(device);

      // 查找目标Service
      BluetoothService? targetService;
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() ==
            BleProtocol.serviceUuid.toLowerCase()) {
          targetService = service;
          break;
        }
      }

      if (targetService == null) {
        RunningLogManager.instance.addLog("没有找到目标服务");
        return false;
      }

      _service = targetService;

      // 查找Write Characteristic
      for (var characteristic in targetService.characteristics) {
        final uuid = characteristic.uuid.toString().toLowerCase();
        if (uuid == BleProtocol.writeCharacteristicUuid.toLowerCase()) {
          _writeCharacteristic = characteristic;
        } else if (uuid == BleProtocol.notifyCharacteristicUuid.toLowerCase()) {
          _notifyCharacteristic = characteristic;
        }
      }

      if (_writeCharacteristic == null || _notifyCharacteristic == null) {
        RunningLogManager.instance.addLog("没有找到目标特征");
        return false;
      }

      // 启用通知
      await _notifyCharacteristic!.setNotifyValue(true);

      // 监听通知数据
      _notifySubscription = _notifyCharacteristic!.value.listen((data) {
        _handleNotifyData(data);
      });

      return true;
    } catch (e) {
      RunningLogManager.instance.addLog(e.toString());
      return false;
    }
  }

  /// 处理通知数据
  void _handleNotifyData(List<int> data) {
    RunningLogManager.instance.addLog(
        "收到通知数据：${data.map((b) => b.toRadixString(16).toUpperCase()).join(' ')}");
    // 解析回复数据包
    final response = BleProtocol.parseReplyPacket(data);
    if (response == null) {
      RunningLogManager.instance.addLog("通知数据为空");
      return;
    }

    RunningLogManager.instance.addLog(
        "解析response cmd：${response.cmd.toRadixString(16)}, err： ${response.err.toRadixString(16)}, data： ${response.data.map((e) => e.toRadixString(16)).join(' ')}");

    // 查找对应的Completer
    final completer = _responseCompleters.remove(response.cmd);
    if (completer != null && !completer.isCompleted) {
      completer.complete(response);
    }

    // 广播回复数据
    _responseController.add(response);
  }

  /// 发送命令并等待回复
  ///
  /// [cmd] 命令字节
  /// [data] 数据部分（可选）
  /// [timeout] 超时时间（默认5秒）
  ///
  /// 返回回复数据，如果超时或失败返回null
  Future<BleResponse?> sendCommand(
    int cmd, {
    List<int>? data,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (_writeCharacteristic == null) {
      // TODO: 处理未初始化的情况
      return null;
    }

    // 构建数据包
    final packet = BleProtocol.buildSendPacket(cmd, data: data);

    // 创建Completer等待回复
    final completer = Completer<BleResponse>();
    _responseCompleters[cmd] = completer;

    try {
      // 发送数据包
      await _writeCharacteristic!.write(
        packet,
        withoutResponse: false, // TODO: 确认是否需要响应
      );

      // 等待回复
      BleResponse? response;
      try {
        response = await completer.future.timeout(timeout);
      } catch (e) {
        _responseCompleters.remove(cmd);
        return null;
      }

      return response;
    } catch (e) {
      // TODO: 处理发送失败的情况
      _responseCompleters.remove(cmd);
      return null;
    }
  }

  /// 发送命令（不等待回复）
  ///
  /// [cmd] 命令字节
  /// [data] 数据部分（可选）
  ///
  /// 返回是否发送成功
  Future<bool> sendCommandWithoutResponse(
    int cmd, {
    List<int>? data,
  }) async {
    if (_writeCharacteristic == null) {
      return false;
    }

    try {
      final packet = BleProtocol.buildSendPacket(cmd, data: data);
      RunningLogManager.instance.addLog(
          "发送数据：${packet.map((b) => b.toRadixString(16).toUpperCase()).join(' ')}");
      await _writeCharacteristic!.write(
        packet,
        withoutResponse: true,
      );
      return true;
    } catch (e) {
      // TODO: 处理发送失败
      return false;
    }
  }

  /// 监听回复数据流
  ///
  /// 返回回复数据流
  Stream<BleResponse> get responseStream => _responseController.stream;

  /// 清理资源
  void dispose() {
    _notifySubscription?.cancel();
    _responseCompleters.clear();
    _responseController.close();
    _device = null;
    _service = null;
    _writeCharacteristic = null;
    _notifyCharacteristic = null;
  }

  // ==================== 便捷方法 ====================

  /// 设置温度
  ///
  /// [temperature] 温度值（单位：0.1摄氏度），范围：600-1200
  ///
  /// 返回回复数据
  Future<void> setTemperature(int temperature) async {
    sendCommandWithoutResponse(
      BleCommand.tempLevelSet.value,
      data: [
        temperature & 0xFF,
        (temperature >> 8) & 0xFF,
      ],
    );
  }

  /// 获取温度
  ///
  /// 返回回复数据
  Future<void> getTemperature() async {
    sendCommandWithoutResponse(BleCommand.tempLevelGet.value);
  }

  /// 设置定时
  ///
  /// [seconds] 定时时长（单位：秒），范围：3600-86400
  /// [gearNumber] 档位编号（可选，0=绿档, 1=黄档, 2=白档）
  /// 如果不指定档位，设置当前档位的定时
  ///
  /// 返回回复数据
  Future<void> setTimer(int seconds, {int? gearNumber}) async {
    // 构建数据：如果指定了档位，档位编号放在最前面，然后是定时秒数（4字节）
    final List<int> data = [];

    if (gearNumber != null) {
      // 档位编号（1字节）
      data.add(gearNumber & 0xFF);
    }

    // 定时秒数（4字节，小端序）
    data.addAll([
      seconds & 0xFF,
      (seconds >> 8) & 0xFF,
      (seconds >> 16) & 0xFF,
      (seconds >> 24) & 0xFF,
    ]);

    sendCommandWithoutResponse(
      BleCommand.timeGapSet.value,
      data: data,
    );
  }

  /// 获取定时
  ///
  /// [gearNumber] 档位编号（可选，0=绿档, 1=黄档, 2=白档）
  /// 如果不指定档位，返回当前档位的定时
  ///
  /// 返回回复数据
  Future<void> getTimer({int? gearNumber}) async {
    // 如果协议支持在获取定时命令中指定档位，需要在数据中包含档位编号
    // 如果协议不支持，可能需要通过其他方式获取，或者定时是全局的
    List<int>? data;
    if (gearNumber != null) {
      // 假设档位编号作为数据发送
      data = [gearNumber & 0xFF];
    }
    sendCommandWithoutResponse(BleCommand.timeGapGet.value, data: data);
  }

  /// 设置工作模式
  ///
  /// [mode] 模式：0=驱蚊模式, 1=香氛模式
  /// [gear] 档位：0=正常/提神, 1=强力/安眠
  ///
  /// 返回回复数据
  Future<void> setWorkMode(int mode, int gear) async {
    sendCommandWithoutResponse(
      BleCommand.workSet.value,
      data: [mode & 0xFF, gear & 0xFF],
    );
  }

  /// 获取工作模式
  ///
  /// 返回回复数据
  Future<void> getWorkMode() async {
    sendCommandWithoutResponse(BleCommand.workGet.value);
  }

  /// APP鉴权
  ///
  /// [randomData] 8字节随机数
  ///
  /// 返回回复数据
  Future<void> appAuth(List<int> randomData) async {
    if (randomData.length != 8) {
      throw ArgumentError('随机数必须是8字节');
    }
    sendCommandWithoutResponse(
      BleCommand.appAuth.value,
      data: randomData,
    );
  }

  /// MCU鉴权
  ///
  /// [authData] 8字节鉴权数据
  ///
  /// 返回回复数据
  Future<void> mcuAuth(List<int> authData) async {
    if (authData.length != 8) {
      throw ArgumentError('鉴权数据必须是8字节');
    }
    sendCommandWithoutResponse(
      BleCommand.mcuAuth.value,
      data: authData,
    );
  }
}
