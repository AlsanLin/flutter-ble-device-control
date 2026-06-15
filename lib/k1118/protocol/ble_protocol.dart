import '../util/utils.dart';

/// Command enumeration for the BLE device protocol.
enum BleCommand {
  /// Set temperature (0x01)
  tempLevelSet(0x01),

  /// Get configured temperature (0x02)
  tempLevelGet(0x02),

  /// Set timer (0x03)
  timeGapSet(0x03),

  /// Get timer (0x04)
  timeGapGet(0x04),

  /// Set work mode (0x05)
  workSet(0x05),

  /// Get work mode (0x06)
  workGet(0x06),

  /// APP authentication (0x80)
  appAuth(0x80),

  /// MCU authentication (0x81)
  mcuAuth(0x81);

  final int value;
  const BleCommand(this.value);
}

/// BLE communication protocol wrapper.
///
/// Handles building and parsing binary data packets for BLE communication.
class BleProtocol {
  // ==================== BLE UUID Definitions ====================

  /// Service UUID
  static const String serviceUuid = '4a400001-b5a3-f393-abcd-e50e24dcca99';

  /// Write (no response) Characteristic UUID
  static const String writeCharacteristicUuid =
      '4a400002-b5a3-f393-abcd-e50e24dcca99';

  /// Notify Characteristic UUID
  static const String notifyCharacteristicUuid =
      '4a400003-b5a3-f393-abcd-e50e24dcca99';

  // ==================== Packet Header Definitions ====================

  /// Send packet header byte 1
  static const int sendHeaderByte1 = 0x50;

  /// Send packet header byte 2
  static const int sendHeaderByte2 = 0xA0;

  /// Reply packet header byte 1
  static const int replyHeaderByte1 = 0x51;

  /// Reply packet header byte 2
  static const int replyHeaderByte2 = 0xA1;

  /// Reserved byte after CMD in send packets (always 0)
  static const int sendReservedByte = 0x00;

  // ==================== Packet Construction ====================

  /// Builds a send packet.
  ///
  /// Format: [0x50] [0xA0] [CMD] [0x00] [LEN_L] [LEN_H] LEN* [DATA] [CRC16_L] [CRC16_H]
  /// CRC16 is calculated starting from CMD, covering CMD + reserved byte + length + data.
  ///
  /// [cmd] Command byte
  /// [data] Optional data payload
  ///
  /// Returns the complete packet as a byte array.
  static List<int> buildSendPacket(int cmd, {List<int>? data}) {
    final dataBytes = data ?? [];
    final dataLength = dataBytes.length;

    // Build CRC input: CMD + reserved(0) + length(low) + length(high) + data
    final crcData = <int>[
      cmd,
      sendReservedByte,
      dataLength & 0xFF, // LEN_L
      (dataLength >> 8) & 0xFF, // LEN_H
      ...dataBytes,
    ];

    // Calculate CRC16 starting from CMD
    final crc = Utils.crc16Xmodem(crcData);
    final crcLow = crc & 0xFF;
    final crcHigh = (crc >> 8) & 0xFF;

    // Assemble complete packet
    return [
      sendHeaderByte1, // 0x50
      sendHeaderByte2, // 0xA0
      cmd,
      sendReservedByte, // 0x00 (reserved)
      dataLength & 0xFF, // LEN_L
      (dataLength >> 8) & 0xFF, // LEN_H
      ...dataBytes,
      crcLow, // CRC16_L
      crcHigh, // CRC16_H
    ];
  }

  /// Parses a reply packet.
  ///
  /// Format: [0x51] [0xA1] [CMD] [ERR] [LEN_L] [LEN_H] LEN*[DATA] [CRC16_L] [CRC16_H]
  ///
  /// [packet] Raw received byte array
  ///
  /// Returns parsed response, or null if parsing fails.
  static BleResponse? parseReplyPacket(List<int> packet) {
    // Minimum packet length: header(2) + CMD(1) + ERR(1) + length(2) + CRC(2) = 8 bytes
    if (packet.length < 8) return null;

    // Verify header
    if (packet[0] != replyHeaderByte1 || packet[1] != replyHeaderByte2) {
      return null;
    }

    final cmd = packet[2];
    final err = packet[3];
    final lenLow = packet[4];
    final lenHigh = packet[5];
    final dataLength = lenLow | (lenHigh << 8);

    // Verify packet length
    final expectedLength = 8 + dataLength;
    if (packet.length < expectedLength) return null;

    // Extract data
    final data = packet.sublist(6, 6 + dataLength);

    // Extract CRC
    final crcLow = packet[6 + dataLength];
    final crcHigh = packet[6 + dataLength + 1];
    final receivedCrc = crcLow | (crcHigh << 8);

    // Verify CRC starting from CMD
    final crcData = <int>[cmd, err, lenLow, lenHigh, ...data];
    final calculatedCrc = Utils.crc16Xmodem(crcData);
    if (receivedCrc != calculatedCrc) return null; // CRC mismatch

    return BleResponse(cmd: cmd, err: err, data: data);
  }

  // ==================== Command Data Builders ====================

  /// Builds set temperature command packet.
  ///
  /// [temperature] Temperature in 0.1°C units, range: 600-1200 (60.0°C-120.0°C)
  ///
  /// Returns packet byte array (little-endian).
  static List<int> buildSetTemperaturePacket(int temperature) {
    // Example: [0x20, 0x03] = 0x0320 = 800 = 80.0°C (little-endian)
    final data = [
      temperature & 0xFF, // low byte
      (temperature >> 8) & 0xFF, // high byte
    ];
    return buildSendPacket(BleCommand.tempLevelSet.value, data: data);
  }

  /// Builds get temperature command packet.
  static List<int> buildGetTemperaturePacket() {
    return buildSendPacket(BleCommand.tempLevelGet.value);
  }

  /// Builds set timer command packet.
  ///
  /// [seconds] Timer duration in seconds, range: 3600-86400 (1h-24h)
  ///
  /// Returns packet byte array (little-endian).
  static List<int> buildSetTimerPacket(int seconds) {
    // Example: [0x10, 0x0e, 0x00, 0x00] = 0x00000e10 = 3600 = 1h (little-endian)
    final data = [
      seconds & 0xFF,
      (seconds >> 8) & 0xFF,
      (seconds >> 16) & 0xFF,
      (seconds >> 24) & 0xFF,
    ];
    return buildSendPacket(BleCommand.timeGapSet.value, data: data);
  }

  /// Builds get timer command packet.
  static List<int> buildGetTimerPacket() {
    return buildSendPacket(BleCommand.timeGapGet.value);
  }

  /// Builds set work mode command packet.
  ///
  /// [mode] Mode: 0=mosquito repellent, 1=fragrance diffuser
  /// [gear] Gear: 0=normal/refreshing, 1=strong/sleep
  ///
  /// Returns packet byte array.
  static List<int> buildSetWorkModePacket(int mode, int gear) {
    // Example: [0x00, 0x01] = mosquito mode + strong
    final data = [mode & 0xFF, gear & 0xFF];
    return buildSendPacket(BleCommand.workSet.value, data: data);
  }

  /// Builds get work mode command packet.
  static List<int> buildGetWorkModePacket() {
    return buildSendPacket(BleCommand.workGet.value);
  }

  /// Builds APP authentication command packet.
  ///
  /// [randomData] 8-byte random number
  ///
  /// Returns packet byte array.
  static List<int> buildAppAuthPacket(List<int> randomData) {
    if (randomData.length != 8) {
      throw ArgumentError('Random data must be exactly 8 bytes');
    }
    return buildSendPacket(BleCommand.appAuth.value, data: randomData);
  }

  /// Builds MCU authentication command packet.
  ///
  /// [authData] 8-byte authentication data
  ///
  /// Returns packet byte array.
  static List<int> buildMcuAuthPacket(List<int> authData) {
    if (authData.length != 8) {
      throw ArgumentError('Auth data must be exactly 8 bytes');
    }
    return buildSendPacket(BleCommand.mcuAuth.value, data: authData);
  }
}

/// Parsed reply packet result.
class BleResponse {
  /// Command byte
  final int cmd;

  /// Error flag byte (0 = success, non-zero = error)
  final int err;

  /// Data payload
  final List<int> data;

  BleResponse({required this.cmd, required this.err, required this.data});

  /// Whether the response indicates success (err == 0)
  bool get isSuccess => err == 0;

  /// Get error message string
  String? get errorMessage {
    if (isSuccess) return null;
    return 'Error code: 0x${err.toRadixString(16).toUpperCase()}';
  }
}