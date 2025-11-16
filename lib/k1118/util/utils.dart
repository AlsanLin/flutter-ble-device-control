/// K11-18 工具类
///
/// 提供各种工具方法，包括CRC校验等
class Utils {
  /// CRC-16/XMODEM 多项式
  static const int _crc16XmodemPolynomial = 0x1021;

  /// 计算 CRC-16/XMODEM 校验值
  ///
  /// 按 CRC-16/XMODEM 方式计算，例如 [0x01, 0x02, 0x03, 0x04] 的结果是 0x0D03
  /// 低字节：0x03，高字节：0x0D
  ///
  /// [data] 输入数据字节数组
  ///
  /// 返回 16 位 CRC 校验值
  static int crc16Xmodem(List<int> data) {
    // 初始值为 0
    int crc = 0;

    // 遍历每个字节
    for (int i = 0; i < data.length; i++) {
      // 将当前字节左移8位后与CRC异或
      crc ^= (data[i] & 0xFF) << 8;

      // 对8位进行循环处理
      for (int j = 0; j < 8; j++) {
        // 检查最高位是否为1
        if ((crc & 0x8000) != 0) {
          // 如果最高位为1，左移1位后与多项式异或
          crc = ((crc << 1) ^ _crc16XmodemPolynomial) & 0xFFFF;
        } else {
          // 如果最高位为0，只左移1位
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }

    return crc;
  }

  /// 计算 CRC-16/XMODEM 校验值（返回字节数组）
  ///
  /// [data] 输入数据字节数组
  ///
  /// 返回包含低字节和高字节的列表 [低字节, 高字节]
  static List<int> crc16XmodemBytes(List<int> data) {
    final crc = crc16Xmodem(data);
    // 低字节在前，高字节在后
    return [crc & 0xFF, (crc >> 8) & 0xFF];
  }

  /// 计算 CRC-16/XMODEM 校验值（返回十六进制字符串）
  ///
  /// [data] 输入数据字节数组
  ///
  /// 返回十六进制字符串，例如 "0D03"
  static String crc16XmodemHex(List<int> data) {
    final crc = crc16Xmodem(data);
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }
}
