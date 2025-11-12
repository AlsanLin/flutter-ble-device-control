import 'package:get/get.dart';
import '../models/gear_model.dart';
import '../models/mode_model.dart';

/// 设备控制器 - 管理设备连接状态、模式选择和档位控制
class DeviceController extends GetxController {
  // ==================== 设备连接状态 ====================
  /// 设备名称
  final RxString deviceName = 'K11-18-Alpha'.obs;
  
  /// 是否已连接
  final RxBool isConnected = true.obs;

  // ==================== 模式选择 ====================
  /// 当前模式
  final Rx<ModeModel> currentMode = ModeModel(
    currentMode: ModeType.mosquitoRepellent,
    mosquitoSubMode: MosquitoSubMode.normal,
  ).obs;

  // ==================== 档位控制 ====================
  /// 档位列表
  final RxList<GearModel> gears = <GearModel>[
    GearModel(
      number: 1,
      name: '绿档',
      color: 'green',
      timerHours: 8,
      isSelected: true,
    ),
    GearModel(
      number: 2,
      name: '黄档',
      color: 'yellow',
      timerHours: 8,
      isSelected: false,
    ),
    GearModel(
      number: 3,
      name: '白档',
      color: 'white',
      timerHours: 8,
      isSelected: false,
    ),
  ].obs;

  // ==================== 方法 ====================
  
  /// 连接设备
  void connect() {
    isConnected.value = true;
    // TODO: 实现实际的连接逻辑
  }
  
  /// 断开连接
  void disconnect() {
    isConnected.value = false;
    // TODO: 实现实际的断开连接逻辑
  }

  /// 切换模式（驱蚊模式/香氛模式）
  void switchMode(ModeType mode) {
    currentMode.value = currentMode.value.copyWith(
      currentMode: mode,
      // 切换到香氛模式时，清除驱蚊子模式
      mosquitoSubMode: mode == ModeType.mosquitoRepellent 
          ? currentMode.value.mosquitoSubMode ?? MosquitoSubMode.normal
          : null,
    );
  }

  /// 切换驱蚊子模式（正常驱蚊/强力驱蚊）
  void switchMosquitoSubMode(MosquitoSubMode subMode) {
    if (currentMode.value.currentMode == ModeType.mosquitoRepellent) {
      currentMode.value = currentMode.value.copyWith(
        mosquitoSubMode: subMode,
      );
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

  /// 修改档位定时
  void updateGearTimer(int gearNumber, int hours) {
    for (int i = 0; i < gears.length; i++) {
      if (gears[i].number == gearNumber) {
        gears[i] = gears[i].copyWith(timerHours: hours);
        break;
      }
    }
  }

  /// 打开设置页面
  void openSettings() {
    // TODO: 实现设置页面导航
    Get.snackbar('提示', '设置功能待开发');
  }
}

