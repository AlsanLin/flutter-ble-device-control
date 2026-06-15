import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';
import '../widgets/device_connection_card.dart';
import '../widgets/hexagon_icon.dart';
import '../widgets/mode_selection_card.dart';
import '../widgets/gear_control_card.dart';

/// Device control main page
class DeviceControlPage extends StatelessWidget {
  const DeviceControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize controller
    final controller = Get.put(DeviceController());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        // Top app bar
        title: _buildHeader(controller),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Content area
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Top spacing
                    SizedBox(height: 10.h),
                    // Device connection card
                    const DeviceConnectionCard(),
                    // Mode selection card
                    const ModeSelectionCard(),
                    // Gear control card
                    const GearControlCard(),
                    // Bottom spacing
                    SizedBox(height: 20.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the top app bar
  Widget _buildHeader(DeviceController controller) {
    return Container(
      width: double.infinity,
      // padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
      // decoration: BoxDecoration(
        // color: Colors.white,
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withOpacity(0.05),
        //     blurRadius: 4,
        //     offset: const Offset(0, 2),
        //   ),
        // ],
      // ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Device model (centered)
          Text(
            'K11-18',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          // Settings button (right)
          Positioned(
            right: 0,
            child: GestureDetector(
              onTap: () => controller.openSettings(),
              child: Container(
                width: 40.w,
                height: 40.w,
                // decoration: BoxDecoration(
                //   shape: BoxShape.circle,
                //   color: Colors.grey.shade100,
                // ),
                child: Icon(
                  Icons.settings_outlined,
                  size: 30,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
