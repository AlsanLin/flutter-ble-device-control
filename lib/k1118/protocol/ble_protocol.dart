import '../util/utils.dart';

/// 命令枚举
enum BleCommand {
  /// 设置温度 (0x01)
  tempLevelSet(0x01),

  /// 获取设定的温度 (0x02)
  tempLevelGet(0x02),

  /// 设置定时 (0x03)
  timeGapSet(0x03),

  /// 获取定时 (0x04)
  timeGapGet(0x04),

  /// 工作模式设置 (0x05)
  workSet(0x05),

  /// 获取工作模式 (0x06)
  workGet(0x06),

  /// APP鉴权 (0x80)
  appAuth(0x80),

  /// MCU鉴权 (0x81)
  mcuAuth(0x81);

  final int value;
  const BleCommand(this.value);
}

/// BLE 通信协议封装类
///
/// 负责构建和解析蓝牙通信数据包
class BleProtocol {
  // ==================== BLE UUID 定义 ====================

  /// Service UUID
  static const String serviceUuid = '4a400001-b5a3-f393-abcd-e50e24dcca99';

  /// Write (no response) Characteristic UUID
  static const String writeCharacteristicUuid =
      '4a400002-b5a3-f393-abcd-e50e24dcca99';

  /// Notify Characteristic UUID
  static const String notifyCharacteristicUuid =
      '4a400003-b5a3-f393-abcd-e50e24dcca99';

  // ==================== 数据包头部定义 ====================

  /// 发送数据包头部字节1
  static const int sendHeaderByte1 = 0x50;

  /// 发送数据包头部字节2
  static const int sendHeaderByte2 = 0xA0;

  /// 回复数据包头部字节1
  static const int replyHeaderByte1 = 0x51;

  /// 回复数据包头部字节2
  static const int replyHeaderByte2 = 0xA1;

  /// 发送数据包中CMD后的固定字节（保留，固定为0）
  static const int sendReservedByte = 0x00;

  // ==================== 数据包构建 ====================

  /// 构建发送数据包
  ///
  /// 格式: [0x50] [0xA0] [CMD] [0] [LEN_L] [LEN_H] LEN* [DATA] [CRC16_L] [CRC16_H]
  /// CRC16从CMD开始计算，包括CMD、保留字节、长度和数据
  ///
  /// [cmd] 命令字节
  /// [data] 数据部分（可选）
  ///
  /// 返回完整的数据包字节数组
  static List<int> buildSendPacket(int cmd, {List<int>? data}) {
    final dataBytes = data ?? [];
    final dataLength = dataBytes.length;

    // 构建CRC计算部分：CMD + 保留字节(0) + 长度(低字节) + 长度(高字节) + 数据
    final crcData = <int>[
      cmd,
      sendReservedByte,
      dataLength & 0xFF, // LEN_L
      (dataLength >> 8) & 0xFF, // LEN_H
      ...dataBytes,
    ];

    // 计算CRC16（从CMD开始）
    final crc = Utils.crc16Xmodem(crcData);
    final crcLow = crc & 0xFF;
    final crcHigh = (crc >> 8) & 0xFF;

    // 构建完整数据包
    return [
      sendHeaderByte1, // 0x50
      sendHeaderByte2, // 0xA0
      cmd, // CMD
      sendReservedByte, // 0 (保留字节)
      dataLength & 0xFF, // LEN_L
      (dataLength >> 8) & 0xFF, // LEN_H
      ...dataBytes, // DATA
      crcLow, // CRC16_L
      crcHigh, // CRC16_H
    ];
  }

  /// 解析回复数据包
  ///
  /// 格式: [0x51] [0xA1] [CMD] [ERR] [LEN_L] [LEN_H] LEN*[DATA] [CRC16_L] [CRC16_H]
  ///
  /// [packet] 接收到的数据包字节数组
  ///
  /// 返回解析结果，如果解析失败返回null
  static BleResponse? parseReplyPacket(List<int> packet) {
    // 最小数据包长度：头部(2) + CMD(1) + ERR(1) + 长度(2) + CRC(2) = 8字节
    if (packet.length < 8) {
      return null;
    }

    // 检查头部
    if (packet[0] != replyHeaderByte1 || packet[1] != replyHeaderByte2) {
      return null;
    }

    final cmd = packet[2];
    final err = packet[3];
    final lenLow = packet[4];
    final lenHigh = packet[5];
    final dataLength = lenLow | (lenHigh << 8);

    // 检查数据包长度
    final expectedLength =
        8 + dataLength; // 头部(2) + CMD(1) + ERR(1) + 长度(2) + 数据 + CRC(2)
    if (packet.length < expectedLength) {
      return null;
    }

    // 提取数据
    final data = packet.sublist(6, 6 + dataLength);

    // 提取CRC
    final crcLow = packet[6 + dataLength];
    final crcHigh = packet[6 + dataLength + 1];
    final receivedCrc = crcLow | (crcHigh << 8);

    // 验证CRC（从CMD开始计算）
    final crcData = <int>[
      cmd,
      err,
      lenLow,
      lenHigh,
      ...data,
    ];
    final calculatedCrc = Utils.crc16Xmodem(crcData);

    if (receivedCrc != calculatedCrc) {
      // CRC校验失败
      return null;
    }

    return BleResponse(
      cmd: cmd,
      err: err,
      data: data,
    );
  }

  // ==================== 命令数据构建辅助方法 ====================

  /// 构建设置温度命令数据包
  ///
  /// [temperature] 温度值（单位：0.1摄氏度），范围：600-1200 (即60.0°C-120.0°C)
  ///
  /// 返回数据包字节数组
  static List<int> buildSetTemperaturePacket(int temperature) {
    // TODO: 添加温度范围验证 (600-1200)
    // TODO: 确认字节序（小端还是大端）
    // 根据示例 [20 03] = 0x0320 = 800 = 80摄氏度，应该是小端序
    final data = [
      temperature & 0xFF, // 低字节
      (temperature >> 8) & 0xFF, // 高字节
    ];
    return buildSendPacket(BleCommand.tempLevelSet.value, data: data);
  }

  /// 构建获取温度命令数据包
  ///
  /// 返回数据包字节数组
  static List<int> buildGetTemperaturePacket() {
    return buildSendPacket(BleCommand.tempLevelGet.value);
  }

  /// 构建设置定时命令数据包
  ///
  /// [seconds] 定时时长（单位：秒），范围：3600-86400 (即1小时-24小时)
  ///
  /// 返回数据包字节数组
  static List<int> buildSetTimerPacket(int seconds) {
    // TODO: 添加时间范围验证 (3600-86400)
    // TODO: 确认字节序（小端还是大端）
    // 根据示例 [10 0e 00 00] = 0x00000e10 = 3600 = 1h，应该是小端序
    final data = [
      seconds & 0xFF,
      (seconds >> 8) & 0xFF,
      (seconds >> 16) & 0xFF,
      (seconds >> 24) & 0xFF,
    ];
    return buildSendPacket(BleCommand.timeGapSet.value, data: data);
  }

  /// 构建获取定时命令数据包
  ///
  /// 返回数据包字节数组
  static List<int> buildGetTimerPacket() {
    return buildSendPacket(BleCommand.timeGapGet.value);
  }

  /// 构建工作模式设置命令数据包
  ///
  /// [mode] 模式：0=驱蚊模式, 1=香氛模式
  /// [gear] 档位：0=正常/提神, 1=强力/安眠
  ///
  /// 返回数据包字节数组
  static List<int> buildSetWorkModePacket(int mode, int gear) {
    // TODO: 添加模式和档位范围验证 (0-1)
    // TODO: 确认字节序和具体含义
    // 根据示例 [00 01] = 驱蚊模式,强力驱蚊
    final data = [
      mode & 0xFF,
      gear & 0xFF,
    ];
    return buildSendPacket(BleCommand.workSet.value, data: data);
  }

  /// 构建获取工作模式命令数据包
  ///
  /// 返回数据包字节数组
  static List<int> buildGetWorkModePacket() {
    return buildSendPacket(BleCommand.workGet.value);
  }

  /// 构建APP鉴权命令数据包
  ///
  /// [randomData] 8字节随机数
  ///
  /// 返回数据包字节数组
  static List<int> buildAppAuthPacket(List<int> randomData) {
    // TODO: 添加随机数长度验证 (必须8字节)
    // TODO: 实现鉴权逻辑
    if (randomData.length != 8) {
      throw ArgumentError('随机数必须是8字节');
    }
    return buildSendPacket(BleCommand.appAuth.value, data: randomData);
  }

  /// 构建MCU鉴权命令数据包
  ///
  /// [authData] 8字节鉴权数据
  ///
  /// 返回数据包字节数组
  static List<int> buildMcuAuthPacket(List<int> authData) {
    // TODO: 添加鉴权数据长度验证 (必须8字节)
    // TODO: 实现MCU鉴权逻辑
    if (authData.length != 8) {
      throw ArgumentError('鉴权数据必须是8字节');
    }
    return buildSendPacket(BleCommand.mcuAuth.value, data: authData);
  }
}

/// 回复数据包解析结果
class BleResponse {
  /// 命令字节
  final int cmd;

  /// 错误标志字节（0表示成功，非0表示错误）
  final int err;

  /// 数据部分
  final List<int> data;

  BleResponse({
    required this.cmd,
    required this.err,
    required this.data,
  });

  /// 是否成功（err == 0）
  bool get isSuccess => err == 0;

  /// 获取错误信息
  String? get errorMessage {
    if (isSuccess) return null;
    // TODO: 根据err值返回具体的错误信息
    return '错误代码: 0x${err.toRadixString(16).toUpperCase()}';
  }
}
