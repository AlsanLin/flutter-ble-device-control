import 'package:dio/dio.dart';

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
    print('response:${debug}');
    _isInit = true;
    return debug;
  }
}