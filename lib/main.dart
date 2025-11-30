import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/bounded_viewport_rule.dart';
import 'src/wide_gamut_fixes.dart';

final plugin = FlutterProtoLints();

class FlutterProtoLints extends Plugin {
  @override
  String get name => 'Flutter proto lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(BoundedViewportRule());

    registry.registerWarningRule(AvoidColorWithOpacityRule());
    registry.registerFixForRule(
      AvoidColorWithOpacityRule.code,
      UseColorWithValues.new,
    );
  }
}
