import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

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
      ),
      body: RunningLogWidget(),
    );
  }
}