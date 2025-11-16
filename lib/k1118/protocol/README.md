# K11-18 蓝牙通信协议封装

## 概述

本目录包含 K11-18 设备的蓝牙通信协议封装，实现了完整的通信协议栈。

## 文件说明

### `ble_protocol.dart`
协议层封装，负责：
- 数据包的构建和解析
- CRC16 校验计算
- 命令定义和辅助方法

### `ble_communication.dart`
通信层封装，负责：
- 蓝牙设备连接管理
- 服务发现和特征值操作
- 命令发送和回复接收
- 数据流管理

## BLE UUID 定义

- **Service UUID**: `4a400001-b5a3-f393-abcd-e50e24dcca99`
- **Write Characteristic UUID**: `4a400002-b5a3-f393-abcd-e50e24dcca99`
- **Notify Characteristic UUID**: `4a400003-b5a3-f393-abcd-e50e24dcca99`

## 通信协议格式

### 发送数据包格式
```
[0x50] [0xA0] [CMD] [0] [LEN_L] [LEN_H] LEN* [DATA] [CRC16_L] [CRC16_H]
```

### 回复数据包格式
```
[0x51] [0xA1] [CMD] [ERR] [LEN_L] [LEN_H] LEN*[DATA] [CRC16_L] [CRC16_H]
```

**说明**：
- CRC16 从 CMD 开始计算，包括 CMD、保留字节/错误标志、长度和数据
- 发送数据包中 CMD 后的字节固定为 0（保留）
- 回复数据包中 CMD 后的字节为错误标志（0 表示成功）

## 命令列表

| 命令 | 简写 | 说明 | 数据长度 | 范围 |
|------|------|------|----------|------|
| 0x01 | TEMP_LEVEL_SET | 设置温度 | 2字节 | 600-1200 (60.0°C-120.0°C) |
| 0x02 | TEMP_LEVEL_GET | 获取设定的温度 | 2字节 | - |
| 0x03 | TIME_GAP_SET | 设置定时 | 4字节 | 3600-86400 (1h-24h) |
| 0x04 | TIME_GAP_GET | 获取定时 | 4字节 | - |
| 0x05 | WORK_SET | 工作模式设置 | 2字节 | 模式:0-1, 档位:0-1 |
| 0x06 | WORK_GET | 获取工作模式 | 2字节 | - |
| 0x80 | APP_AUTH | APP鉴权 | 8字节 | - |
| 0x81 | MCU_AUTH | MCU鉴权 | 8字节 | - |

## 使用示例

### 1. 初始化通信

```dart
import 'package:k1118/protocol/ble_communication.dart';
import 'package:flutter_blue/flutter_blue.dart';

// 假设已连接到设备
BluetoothDevice device = ...;

// 创建通信实例
final bleComm = BleCommunication();

// 初始化
final success = await bleComm.initialize(device);
if (!success) {
  print('初始化失败');
  return;
}
```

### 2. 发送命令并等待回复

```dart
// 设置温度（80.0°C = 800 * 0.1°C）
final response = await bleComm.setTemperature(800);
if (response != null && response.isSuccess) {
  print('设置成功');
  print('返回数据: ${response.data}');
} else {
  print('设置失败: ${response?.errorMessage}');
}
```

### 3. 设置定时（8小时 = 28800秒）

```dart
final response = await bleComm.setTimer(28800);
if (response != null && response.isSuccess) {
  print('定时设置成功');
}
```

### 4. 设置工作模式

```dart
// 驱蚊模式，强力驱蚊
final response = await bleComm.setWorkMode(0, 1);
if (response != null && response.isSuccess) {
  print('工作模式设置成功');
}
```

### 5. 获取设备状态

```dart
// 获取温度
final tempResponse = await bleComm.getTemperature();
if (tempResponse != null && tempResponse.isSuccess) {
  // 解析温度值（小端序）
  final temp = tempResponse.data[0] | (tempResponse.data[1] << 8);
  print('当前温度: ${temp * 0.1}°C');
}

// 获取定时
final timerResponse = await bleComm.getTimer();
if (timerResponse != null && timerResponse.isSuccess) {
  // 解析定时值（小端序）
  final seconds = timerResponse.data[0] | 
                  (timerResponse.data[1] << 8) |
                  (timerResponse.data[2] << 16) |
                  (timerResponse.data[3] << 24);
  print('当前定时: ${seconds ~/ 3600}小时');
}
```

### 6. 监听回复数据流

```dart
// 监听所有回复数据
bleComm.responseStream.listen((response) {
  print('收到回复: CMD=0x${response.cmd.toRadixString(16)}, ERR=${response.err}');
  if (response.isSuccess) {
    print('数据: ${response.data}');
  } else {
    print('错误: ${response.errorMessage}');
  }
});
```

### 7. 直接构建数据包（高级用法）

```dart
import 'package:k1118/protocol/ble_protocol.dart';

// 构建设置温度数据包
final packet = BleProtocol.buildSetTemperaturePacket(800);
// 或使用通用方法
final packet2 = BleProtocol.buildSendPacket(
  BleCommand.tempLevelSet.value,
  data: [0x20, 0x03], // 800 = 0x0320 (小端序)
);
```

### 8. 解析回复数据包

```dart
// 假设收到数据
List<int> receivedData = [...];

// 解析数据包
final response = BleProtocol.parseReplyPacket(receivedData);
if (response != null) {
  print('命令: 0x${response.cmd.toRadixString(16)}');
  print('错误标志: ${response.err}');
  print('数据: ${response.data}');
} else {
  print('数据包解析失败或CRC校验失败');
}
```

## 注意事项

1. **字节序**：所有多字节数据使用小端序（低字节在前）
2. **温度单位**：温度值单位为 0.1 摄氏度，例如 800 表示 80.0°C
3. **时间单位**：定时值单位为秒
4. **工作模式**：
   - 模式：0=驱蚊模式, 1=香氛模式
   - 档位：0=正常/提神, 1=强力/安眠
5. **CRC校验**：CRC16 从 CMD 开始计算，使用 CRC-16/XMODEM 算法
6. **错误处理**：回复数据包中的 ERR 字段，0 表示成功，非 0 表示错误

## TODO 事项

代码中标记了以下 TODO 事项，需要根据实际协议完善：

1. **数据验证**：
   - 温度范围验证 (600-1200)
   - 时间范围验证 (3600-86400)
   - 模式和档位范围验证 (0-1)

2. **字节序确认**：
   - 确认温度数据字节序
   - 确认定时数据字节序
   - 确认工作模式数据格式

3. **鉴权逻辑**：
   - 实现 APP 鉴权逻辑
   - 实现 MCU 鉴权逻辑
   - 生成随机数方法

4. **错误处理**：
   - 完善错误代码映射
   - 添加重试机制
   - 添加超时处理优化

5. **通信优化**：
   - 确认 write withoutResponse 的使用
   - 优化数据包发送和接收流程
   - 添加连接状态监听

## 依赖

- `flutter_blue`: 蓝牙通信
- `../util/utils.dart`: CRC16 计算工具

