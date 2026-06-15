import 'dart:async';

class OtaManagerEx{

  String chipRom = '';//芯片型号
  String chipVersion = '';//芯片Version号
  String softRom = '';//romVersion号
  String softVersion = '';//Update软件Version号
  String softSize = '';//Update软件大小

  final StreamController<int> progressController = StreamController.broadcast();
  Stream<int> get progress => progressController.stream.asBroadcastStream();
  StreamSink<int> get progressSink => progressController.sink;

  final StreamController<bool> inUpdateController = StreamController.broadcast();
  Stream<bool> get inUpdate => inUpdateController.stream.asBroadcastStream();
  StreamSink<bool> get inUpdateSink => inUpdateController.sink;

  OtaManagerEx._();

  static final OtaManagerEx _instance = OtaManagerEx._();
  static OtaManagerEx get instance => _instance;
}