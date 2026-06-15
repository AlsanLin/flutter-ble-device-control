/// K11-18 utility functions.
///
/// Provides utility methods including CRC-16/XMODEM checksum calculation.
class Utils {
  /// CRC-16/XMODEM polynomial: 0x1021
  static const int _polynomial = 0x1021;

  /// Calculates CRC-16/XMODEM checksum.
  ///
  /// Example: [0x01, 0x02, 0x03, 0x04] yields 0x0D03.
  /// Low byte: 0x03, High byte: 0x0D.
  ///
  /// [data] Input byte array
  ///
  /// Returns 16-bit CRC value.
  static int crc16Xmodem(List<int> data) {
    int crc = 0; // Initial value

    for (final byte in data) {
      crc ^= (byte << 8); // XOR shifted byte with CRC

      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          // MSB is 1: shift left and XOR with polynomial
          crc = (crc << 1) ^ _polynomial;
        } else {
          // MSB is 0: just shift left
          crc = (crc << 1);
        }
        crc &= 0xFFFF; // Keep within 16 bits
      }
    }

    return crc;
  }

  /// Calculates CRC-16/XMODEM and returns [low byte, high byte].
  static List<int> crc16XmodemBytes(List<int> data) {
    final crc = crc16Xmodem(data);
    return [
      crc & 0xFF, // Low byte
      (crc >> 8) & 0xFF, // High byte
    ];
  }

  /// Calculates CRC-16/XMODEM and returns hex string (e.g. "0D03").
  static String crc16XmodemHex(List<int> data) {
    final bytes = crc16XmodemBytes(data);
    return bytes
        .map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0'))
        .join();
  }
}