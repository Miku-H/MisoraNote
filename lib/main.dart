// lib/main.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:misora_note/constants.dart';
import 'package:misora_note/core/di/di.dart';
import 'package:misora_note/core/network/proxy.dart';
import 'package:misora_note/core/storage/prefs.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 尽早安装 HttpOverrides，确保应用运行期间创建的所有 dart:io HttpClient
  // （Dio、package:http、图片缓存等）都走这里配置的代理。
  HttpOverrides.global = ProxyHttpOverrides();

  // 初始化 FilePath（必须在使用 FilePath 之前调用）
  await FilePath.init();

  await Hive.initFlutter();

  // 加载已保存的代理设置。配置由 ProxySettings 持有，之后在设置页保存
  // 新配置时立即对后续建立的连接生效。
  ProxyConfig proxyConfig;
  try {
    proxyConfig = await Prefs.proxyConfig();
  } catch (_) {
    proxyConfig = const ProxyConfig();
  }
  ProxySettings.update(proxyConfig);

  // 可在此注册 HiveAdapter、打开 Box、加载配置等
  Area initialArea;
  try {
    initialArea = await Prefs.databaseArea();
  } catch (_) {
    initialArea = Area.cn;
  }
  runApp(
    ProviderScope(
      overrides: [areaProvider.overrideWith(() => AreaNotifier(initialArea))],
      child: App(),
    ),
  );
}
