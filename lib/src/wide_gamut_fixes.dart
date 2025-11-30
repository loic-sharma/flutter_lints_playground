import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';

class AvoidColorWithOpacityRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_color_with_opacity',
    'Avoid using Color.withOpacity.',
    correctionMessage: 'Use Color.withValues instead.',
  );

  AvoidColorWithOpacityRule()
    : super(
        name: 'avoid_color_with_opacity',
        description: 'Avoid using Color.withOpacity.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    var visitor = AvoidColorWithOpacityVisitor(this, context);
    registry.addMethodInvocation(this, visitor);
  }
}

class AvoidColorWithOpacityVisitor extends SimpleAstVisitor<void> {
  final AnalysisRule rule;
  final RuleContext context;

  AvoidColorWithOpacityVisitor(this.rule, this.context);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'withOpacity') return;

    var targetType = node.target?.staticType;
    if (targetType is! InterfaceType) {
      // Fallback for tests
      // TODO: Remove
      final target = node.target;
      if (target is InstanceCreationExpression) {
        if (target.constructorName.type.name.lexeme == 'Color') {
          rule.reportAtNode(node.methodName);
        }
      }
      return;
    }

    InterfaceType? targetInterfaceType = targetType;
    while (targetInterfaceType != null) {
      if (targetInterfaceType.element.name == 'Color' &&
          (targetInterfaceType.element.library.name == 'dart.ui' ||
              targetInterfaceType.element.library.name == 'flutter')) {
        rule.reportAtNode(node.methodName);
        return;
      }
      targetInterfaceType = targetInterfaceType.superclass;
    }
  }
}

class UseColorWithValues extends ResolvedCorrectionProducer {
  static const _useColorWithValuesKind = FixKind(
    'dart.fix.useColorWithValues',
    DartFixKindPriority.standard,
    "Use Color.withValues",
  );

  UseColorWithValues({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => _useColorWithValuesKind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final node = this.node;
    if (node is! SimpleIdentifier) return;
    final invocation = node.parent;
    if (invocation is! MethodInvocation) return;

    // Ensure we are looking at the method name
    if (invocation.methodName != node) return;

    // Check arguments
    final arguments = invocation.argumentList.arguments;
    if (arguments.length != 1) return;

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range.node(node), 'withValues');
      builder.addSimpleInsertion(arguments.first.offset, 'alpha: ');
    });
  }
}
