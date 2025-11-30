import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

final plugin = FlutterProtoLints();

class FlutterProtoLints extends Plugin {
  @override
  String get name => 'Flutter proto lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(ViewportBoundedHeightRule());
  }
}

class ViewportBoundedHeightRule extends AnalysisRule {
  // Arguments:
  //
  // * {0} - Child widget. Example: ListView
  // * {1} - Parent widget. Example: Column
  // * {2} - Dimension: 'height' or 'width'. 
  static const LintCode code = LintCode(
    'viewport_must_be_bounded',
    '{0} cannot be the direct child of {1}. '
    '{0} expands to fill the available space, but {1} gives its child infinite {2}.',
    correctionMessage: 'Try wrapping the {0} in an Expanded or Flexible widget.',
  );

  ViewportBoundedHeightRule()
      : super(
          name: 'viewport_must_be_bounded',
          description: 'Scrollable widgets must have finite viewports.',
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
      RuleVisitorRegistry registry, RuleContext context) {
    var visitor = Visitor(this, context);
    registry.addInstanceCreationExpression(this, visitor);
  }
}

class Visitor extends SimpleAstVisitor<void> {
  final AnalysisRule rule;

  final RuleContext context;

  Visitor(this.rule, this.context);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!context.isInLibDir) return;

    // Check if the widget is a ListView
    final type = node.staticType;
    if (type == null ||
        type.element?.name != 'ListView' ||
        type.element?.library?.name != 'flutter') {
      // Fallback to name check if resolution is incomplete or for simple cases
      // This is less robust but helps if full flutter environment isn't set up in tests
      if (node.constructorName.type.name.lexeme != 'ListView') {
        return;
      }
    }

    // Fallback to name check if resolution is incomplete or for simple cases
    // This is less robust but helps if full flutter environment isn't set up in tests
    String? widgetName = type?.element?.name ?? node.constructorName.type.name.lexeme;

    // Determine scroll direction (default is vertical)
    bool isHorizontal = false;
    final scrollDirection = node.argumentList.arguments
        .whereType<NamedExpression>()
        .where((arg) => arg.name.label.name == 'scrollDirection')
        .firstOrNull;
    
    if (scrollDirection != null) {
      final expression = scrollDirection.expression;
      if (expression is PrefixedIdentifier) {
        if (expression.identifier.name == 'horizontal' && 
            expression.prefix.name == 'Axis') {
          isHorizontal = true;
        }
      }
    }

    // Check if parent is a Column or Row
    // Structure: ListView -> ListLiteral (children) -> NamedExpression (children: ) -> ArgumentList -> InstanceCreationExpression (Column/Row)
    
    final parent = node.parent;
    if (parent is! ListLiteral) return;
    
    final grandParent = parent.parent;
    if (grandParent is! NamedExpression) return;
    if (grandParent.name.label.name != 'children') return;

    final greatGrandParent = grandParent.parent;
    if (greatGrandParent is! ArgumentList) return;

    final greatGreatGrandParent = greatGrandParent.parent;
    if (greatGreatGrandParent is! InstanceCreationExpression) return;

    // Determine parent widget type
    String? parentWidgetName;
    final parentType = greatGreatGrandParent.staticType;
    if (parentType != null && parentType.element?.library?.name == 'flutter') {
      parentWidgetName = parentType.element?.name;
    } else {
      // Fallback name check
      parentWidgetName = greatGreatGrandParent.constructorName.type.name.lexeme;
    }

    // Report error if:
    // - Vertical ListView (default) inside Column, OR
    // - Horizontal ListView inside Row
    if (!isHorizontal && parentWidgetName == 'Column') {
      rule.reportAtNode(node, arguments: [widgetName, parentWidgetName!, 'height']);
    } else if (isHorizontal && parentWidgetName == 'Row') {
      rule.reportAtNode(node, arguments: [widgetName, parentWidgetName!, 'width']);
    }
  }
}
