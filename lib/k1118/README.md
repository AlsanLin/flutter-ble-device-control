# K11-18 设备控制模块

## 概述

本模块实现了 K11-18 智能设备的控制界面，使用 GetX 进行状态管理，使用 flutter_screenutil 进行屏幕适配。

## 目录结构

```
lib/k1118/
├── controllers/          # GetX 控制器
│   └── device_controller.dart    # 设备状态管理控制器
├── models/              # 数据模型
│   ├── gear_model.dart           # 档位模型
│   └── mode_model.dart           # 模式模型
├── pages/               # 页面
│   └── device_control_page.dart  # 设备控制主页面
├── widgets/             # 组件
│   ├── device_connection_card.dart    # 设备连接卡片
│   ├── mode_selection_card.dart       # 模式选择卡片
│   ├── gear_control_card.dart         # 档位控制卡片
│   └── hexagon_icon.dart              # 六边形图标组件
├── k1118_main.dart      # 应用入口文件
└── README.md            # 本说明文件
```

## 功能说明

### 1. 设备连接管理
- 显示设备名称和连接状态
- 支持断开连接操作
- 实时更新连接状态

### 2. 模式选择
- **驱蚊模式**：提供正常驱蚊和强力驱蚊两种子模式
- **香氛模式**：香氛功能模式
- 支持模式切换和子模式选择

### 3. 档位控制
- 支持多个档位（绿档、黄档、白档等）
- 每个档位可设置定时时长（1-24小时）
- 支持修改档位定时设置
- 显示当前选中的档位

## 使用方法

### 基本使用

```dart
import 'package:k1118/k1118_main.dart';

// 在应用中启动 K11-18 模块
void main() {
  runApp(const K1118App());
}
```

### 单独使用页面

```dart
import 'package:k1118/pages/device_control_page.dart';

// 导航到设备控制页面
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const DeviceControlPage(),
  ),
);
```

### 使用控制器

```dart
import 'package:get/get.dart';
import 'package:k1118/controllers/device_controller.dart';

// 获取控制器实例
final controller = Get.find<DeviceController>();

// 切换模式
controller.switchMode(ModeType.mosquitoRepellent);

// 选择档位
controller.selectGear(1);

// 修改档位定时
controller.updateGearTimer(1, 8);
```

## 数据模型

### GearModel（档位模型）

```dart
class GearModel {
  final int number;        // 档位编号
  final String name;       // 档位名称
  final String color;      // 档位颜色
  final int timerHours;    // 定时时长（小时）
  final bool isSelected;   // 是否选中
}
```

### ModeModel（模式模型）

```dart
class ModeModel {
  final ModeType currentMode;              // 当前模式类型
  final MosquitoSubMode? mosquitoSubMode; // 驱蚊子模式（可选）
}
```

## 控制器方法

### DeviceController

- `disconnect()` - 断开设备连接
- `switchMode(ModeType mode)` - 切换模式
- `switchMosquitoSubMode(MosquitoSubMode subMode)` - 切换驱蚊子模式
- `selectGear(int gearNumber)` - 选择档位
- `updateGearTimer(int gearNumber, int hours)` - 修改档位定时
- `openSettings()` - 打开设置页面

## 响应式状态

所有状态都使用 GetX 的响应式变量，支持自动更新 UI：

- `deviceName` - 设备名称
- `isConnected` - 连接状态
- `currentMode` - 当前模式
- `gears` - 档位列表

## 屏幕适配

使用 `flutter_screenutil` 进行屏幕适配，所有尺寸使用 `.w`、`.h`、`.sp` 后缀：

```dart
Container(
  width: 100.w,      // 宽度适配
  height: 50.h,      // 高度适配
  child: Text(
    '文本',
    style: TextStyle(fontSize: 16.sp),  // 字体大小适配
  ),
)
```

## 设计规范

- 遵循 Material Design 3 设计规范
- 使用卡片式布局
- 颜色方案：
  - 主色调：蓝色 (#2196F3)
  - 成功色：绿色 (#4CAF50)
  - 警告色：黄色 (#FFC107)
  - 背景色：浅灰色 (#F5F5F5)

## 注意事项

1. 使用前需要确保已安装以下依赖：
   - `get: ^4.5.1`
   - `flutter_screenutil: ^5.0.1`

2. 页面需要在 `ScreenUtilInit` 包裹下使用，或使用 `K1118App` 作为应用入口

3. 控制器使用 `Get.put()` 进行初始化，确保在使用前已初始化

4. 实际设备连接逻辑需要根据具体硬件实现进行集成

## 后续开发建议

1. 实现实际的蓝牙连接逻辑
2. 添加设备设置页面
3. 实现数据持久化（保存用户设置）
4. 添加更多档位选项
5. 优化动画效果
6. 添加错误处理和提示

