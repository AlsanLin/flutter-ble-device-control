import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:realmega_ota/realmega/running_log_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

import '../../running_log_realmega.dart';
import '../../realmega/running_log_manager.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text('Settings'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Get.back();
          },
        ),
      ),
      body: ListView(
        children: [
          GestureDetector(
            onTap: () {
              Get.to(() => RunningLogPage());
            },
            child: Container(
              color: Colors.white,
              margin: EdgeInsets.only(top:(ScreenUtil().setWidth(20))),
              padding: EdgeInsets.only(
                  left: (ScreenUtil().setWidth(20)),
                  right: (ScreenUtil().setWidth(10)),
                  top: (ScreenUtil().setWidth(20)),
                  bottom: (ScreenUtil().setWidth(20))),
              child: Row(
                children: [
                  Text('Running Log', style: TextStyle(fontSize: (ScreenUtil().setSp(16)))),
                  Spacer(),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: (ScreenUtil().setWidth(20)),
                  )
                ],
              ),
            ),
          )

        ],
      ),
    );
  }
}

class RunningLogPage extends StatelessWidget {
  const RunningLogPage({super.key});

  // Save logs to file and share
  Future<void> _shareLogs() async {
    try {
      // Get temp directory
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/running_logs.txt');
      
      // Get log content
      final logs = RunningLogManager.instance.getLogs();
      
      // Write log content to file
      final logsContent = logs.join('\n');
      await file.writeAsString(logsContent);
      
      // Use share_plus to share file
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Running Log',
      );
    } catch (e) {
      // Error handling can be added in production
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Running Log'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Get.back();
          },
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.ios_share_outlined),
            onPressed: _shareLogs,
          ),
        ],
      ),
      body: RunningLogWidget(),
    );
  }
}