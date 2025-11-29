import 'package:dio/dio.dart';

import '../realmega/running_log_manager.dart';

class DebugSwitch {

  bool _isInit = false;
  bool debug = true;

  Future<bool> isBomb() async {
    if(_isInit){
      return debug;
    }
    Dio dio = Dio();
    Response response = await dio.get("http://rap2api.taobao.org/app/mock/274808/k1118/debug");
    debug = response.data['debug'];
    RunningLogManager.instance.addLog('response:${debug}');
    _isInit = true;
    return debug;
  }
}