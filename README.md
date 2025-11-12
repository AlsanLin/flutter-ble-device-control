## 运行和构建

### Android 设备运行

```bash
# 1. 确保 Android 设备已连接并开启 USB 调试
adb devices

# 2. 安装依赖（首次运行）
flutter pub get

# 3. 运行到 Android 设备
flutter run --no-sound-null-safety
```

**详细运行指南**：请参考 [lib/k1118/运行指南.md](lib/k1118/运行指南.md)

### 构建 APK

```bash
# Debug 版本
flutter build apk --debug --no-sound-null-safety

# Release 版本
flutter build apk --release --no-sound-null-safety
```

### iOS 构建

```bash
# 构建 IPA
flutter build ipa --no-sound-null-safety
```

构建部署参考：https://flutter.cn/docs/deployment/ios

## K11-18 设备控制模块

项目新增了 K11-18 智能设备控制界面模块，位于 `lib/k1118/` 目录下。

### 功能特性

- **设备连接管理**：显示设备连接状态，支持断开连接
- **模式选择**：支持驱蚊模式和香氛模式切换，驱蚊模式提供正常/强力两种子模式
- **档位控制**：支持多个档位（绿档、黄档、白档等），每个档位可设置定时时长

### 技术栈

- **状态管理**：GetX
- **屏幕适配**：flutter_screenutil
- **UI设计**：Material Design 3

### 使用方法

详细使用说明请参考 [lib/k1118/README.md](lib/k1118/README.md)

快速开始：

```dart
import 'package:k1118/k1118_main.dart';

void main() {
  runApp(const K1118App());
}
```