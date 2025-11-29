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
        title: Text('设置'),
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
                  Text('运行日志', style: TextStyle(fontSize: (ScreenUtil().setSp(16)))),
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

  // 将日志保存到文件并分享
  Future<void> _shareLogs() async {
    try {
      // 获取临时目录
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/running_logs.txt');
      
      // 获取日志内容
      final logs = RunningLogManager.instance.getLogs();
      
      // 将日志内容写入文件
      final logsContent = logs.join('\n');
      await file.writeAsString(logsContent);
      
      // 使用share_plus分享文件
      await Share.shareXFiles(
        [XFile(file.path)],
        text: '运行日志',
      );
    } catch (e) {
      // 错误处理可以在实际应用中添加
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('运行日志'),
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