# Flutter BLE Device Control App (K11-18)

> A real-world Flutter application for controlling smart devices (mosquito repellent & fragrance diffuser) via Bluetooth Low Energy (BLE).

## Features

- **BLE Device Connection** — Auto-scan, identify target device by manufacturer data, connect & disconnect
- **Dual Mode** — Mosquito repellent mode (normal / strong) and fragrance diffuser mode (refreshing / sleep)
- **Multi-Level Intensity Control** — 3 gear levels (Green / Yellow / White) with independent countdown timers
- **Real-time Temperature Feedback** — Reads device temperature and auto-switches mode/sub-mode
- **OTA Firmware Update** — Over-the-air firmware upgrade support

## Tech Stack

| Layer | Technology |
|-------|-----------|
| **State Management** | GetX |
| **UI** | Material Design 3, flutter_screenutil |
| **Hardware** | Bluetooth Low Energy (BLE), flutter_blue_plus |
| **Protocol** | Custom binary protocol with CRC-16/XMODEM |
| **Platform** | Android / iOS |

## Project Structure

```
lib/
├── k1118/                  # Main device control module
│   ├── controllers/        # GetX controllers (device state, BLE communication)
│   ├── models/             # Data models (gear, mode)
│   ├── pages/              # UI pages (device control, settings)
│   ├── protocol/           # BLE protocol layer (packet build/parse, command set)
│   ├── util/               # CRC-16/XMODEM utilities
│   └── widgets/            # Reusable UI widgets (connection card, gear control, mode selector)
├── realmega/               # RealMega OTA firmware update module
├── util/                   # Shared utilities (BLE manager, logging)
├── constants.dart          # BLE service/characteristic UUIDs
└── main_realmega.dart      # App entry point
```

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on Android device
flutter run --no-sound-null-safety

# Build APK
flutter build apk --release --no-sound-null-safety
```

## How It Works

1. **Scan**: App scans for nearby BLE devices and identifies the target by matching `manufacturerData` (mfg_id + pid)
2. **Connect**: Establishes a BLE connection and discovers the target service/characteristics for write & notify
3. **Auth**: Performs APP → MCU mutual authentication via 8-byte handshake
4. **Control**: Sends temperature setting, gear selection, timer, and work mode commands using a custom binary protocol
5. **Feedback**: Listens to BLE notifications to read current temperature, gear status, and timer state

## Protocol

The app communicates with the device using a custom binary protocol:

- **Packet format**: `[0x50][0xA0][CMD][0x00][LEN_L][LEN_H]...[DATA]...[CRC16_L][CRC16_H]`
- **Commands**: Set Temperature (0x01), Get Temperature (0x02), Set Timer (0x03), Get Timer (0x04), Set Work Mode (0x05), Get Work Mode (0x06), APP Auth (0x80), MCU Auth (0x81)
- **Integrity**: CRC-16/XMODEM checksum on each packet

---

## 中文说明

这是一款真实的 Flutter BLE 智能设备控制应用，用于控制驱蚊器和香氛扩散器。支持蓝牙自动扫描连接、驱蚊/香氛双模式切换、三档强度控制及定时、温度实时反馈与模式自适应、以及 OTA 固件升级。

- 状态管理：GetX
- UI：Material Design 3 + flutter_screenutil
- 硬件：BLE（flutter_blue_plus）
- 协议：自定义二进制协议 + CRC-16/XMODEM 校验

## Author

Liangliang Lin (L3) — Senior Android & Flutter Engineer | 14+ Years
- GitHub: [@AlsanLin](https://github.com/AlsanLin)
- Blog: [alsanlin.github.io/Blog](https://alsanlin.github.io/Blog/)