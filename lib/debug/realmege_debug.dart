import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hex/hex.dart';

import '../constants.dart';
import '../realmega/fcs_util.dart';
import '../realmega/running_log_manager.dart';
import '../util/util.dart';

Timer? timer;
int count = 0;

void main(){
  RunningLogManager.instance.addLog('start debug');
  //> [51 A1] [02] [00] [02 00] [20 03] [AD 50]
  List<int> randMac = [0x51, 0xA1, 0x02, 0x00, 0x02, 0x00, 0x20, 0x03, 0xAD, 0x50];
  String randMacStr = convertBytesEndianType(randMac, randMac.length, EndianType.littleEndian).map((e) => e.toRadixString(16)).join(':');
  RunningLogManager.instance.addLog('随机地址为：$randMacStr');
  // delayedRecursiveCall(5, (){
  //   count ++ ;
  //   RunningLogManager.instance.addLog('count:$count');
  // });
  // timer = Timer.periodic(Duration(milliseconds: 50), (_) {
  //   RunningLogManager.instance.addLog('count: ${++count}');
  // });

  // 取消定时器
  // Future.delayed(Duration(seconds: 5), () => timer?.cancel());

  //字符串转16进制
  // String hexString = APP_OTA_SERVICE_UID;
  // List<int> bytes = HEX.decode(hexString);
  // RunningLogManager.instance.addLog(bytes);
  // //小端模式
  // RunningLogManager.instance.addLog(convertBytesEndianType(bytes, 16, EndianType.littleEndian));

  // List<int> version = [0x00, 0x01, 0x21, 0x12];
  // RunningLogManager.instance.addLog(version.sublist(2));
  // RunningLogManager.instance.addLog(version.sublist(0, 2));
  // RunningLogManager.instance.addLog(convertBytesEndianType(version, 4, EndianType.littleEndian));
  // RunningLogManager.instance.addLog(int.parse('100', radix: 16));

  // List<int> bb = [0x00, 0x01];
  // var result = 0;
  // for (var i = bb.length - 1; i >= 0; i--) {
  //   result = (result * 256) + bb[i];
  // }
  // RunningLogManager.instance.addLog(result);

  //文件解析
  // File _otaFile = File('E:\\AndroidWork\\ota-realmega\\requirementUpdate\\rm1200_ble_serial_flash_ota.hex');
  // File _otaFile = File('/Users/l3/Git/ota-realmega/requirementUpdate/rm1200_ble_serial_flash_ota.hex');
  //
  // if(!_otaFile.existsSync()){
  //   RunningLogManager.instance.addLog("升级文件不存在");
  //   return;
  // }


  // _otaFile.readAsBytes().then((value) {
  //   List<int> _otaContent = String.fromCharCodes(value).codeUnits;
  //   RunningLogManager.instance.addLog('文件大小：${_otaContent.length}');
  //   RunningLogManager.instance.addLog('文件内容：$_otaContent');
  //
  // });

  // _otaFile.readAsLines().then((list) {
  //   RunningLogManager.instance.addLog('文件大小：${list.length}');
  //   // RunningLogManager.instance.addLog('文件内容：$list');
  //   List<String> blockDataStr = list.sublist(4, 1028);
  //   RunningLogManager.instance.addLog('blockData:$blockDataStr');
  //   List<int> blockDataArr = [];
  //   for(String data in blockDataStr){
  //     blockDataArr.addAll(convertBytesEndianType(HEX.decode(data), 4, EndianType.littleEndian));
  //   }
  //   List<int> blockFcs = FCSUtil.calculateFCS(blockDataArr);
  //   RunningLogManager.instance.addLog('blockFcs:${_list2Int(blockFcs)}');
  // });
}

List<String> _list2Int(List<int> bytes) {
  List<String> result = [];
  for (var value in bytes) {
    result.add(value.toRadixString(16));
  }
  return result;
}

Future<void> delayedRecursiveCall(int seconds, Function callback) async {
  if (seconds <= 0) {
    // 达到递归终止条件，返回一个 resolved 的 Future
    return Future.value();
  } else {
    // 创建一个延时 Future
    final future = Future.delayed(const Duration(milliseconds: 100));
    try {
      // 等待延时 Future，并调用回调函数
      await future.then((_) {
        callback();
      });
    } catch (e) {
      // 如果延时 Future 被取消，则抛出异常
      throw "Canceled";
    }
    // 递归调用 delayedRecursiveCall
    return delayedRecursiveCall(seconds - 1, callback);
  }
}