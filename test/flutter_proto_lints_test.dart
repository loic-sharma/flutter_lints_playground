import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/error/listener.dart';
import 'package:flutter_proto_lints/main.dart';
import 'package:test/test.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewportBoundedHeightRuleTest);
  });

  // TODO: The tests use the new keyword to force the parser
  // to create InstanceCreationExpression nodes instead of MethodInvocation nodes
  // without type resolution.
  test('ListView inside Column reports lint', () {
    final code = '''
      import 'package:flutter/material.dart';

      void main() {
        new Column(
          children: [
            new ListView(),
          ],
        );
      }
    ''';

    final result = parseString(content: code);

    final rule = TestRule();
    final context = _MockRuleContext();
    final visitor = Visitor(rule, context);

    // Find the ListView node
    final listView = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<InstanceCreationExpression>() // Column
        .expand((e) => e.argumentList.arguments)
        .whereType<NamedExpression>()
        .where((e) => e.name.label.name == 'children')
        .expand((e) => (e.expression as ListLiteral).elements)
        .whereType<InstanceCreationExpression>()
        .firstWhere((e) => e.constructorName.type.name.lexeme == 'ListView');

    visitor.visitInstanceCreationExpression(listView);

    expect(rule.reportedNodes, hasLength(1));
    expect(rule.reportedNodes.first, equals(listView));
  });

  test('Horizontal ListView inside Column does not report lint', () {
    final code = '''
      import 'package:flutter/material.dart';

      void main() {
        new Column(
          children: [
            new ListView(
              scrollDirection: Axis.horizontal,
            ),
          ],
        );
      }
    ''';

    final result = parseString(content: code);

    final rule = TestRule();
    final context = _MockRuleContext();
    final visitor = Visitor(rule, context);

    // Find the ListView node
    final listView = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<InstanceCreationExpression>() // Column
        .expand((e) => e.argumentList.arguments)
        .whereType<NamedExpression>()
        .where((e) => e.name.label.name == 'children')
        .expand((e) => (e.expression as ListLiteral).elements)
        .whereType<InstanceCreationExpression>()
        .firstWhere((e) => e.constructorName.type.name.lexeme == 'ListView');

    visitor.visitInstanceCreationExpression(listView);

    expect(rule.reportedNodes, isEmpty);
  });

  test('Horizontal ListView inside Row reports lint', () {
    final code = '''
      import 'package:flutter/material.dart';

      void main() {
        new Row(
          children: [
            new ListView(
              scrollDirection: Axis.horizontal,
            ),
          ],
        );
      }
    ''';

    final result = parseString(content: code);

    final rule = TestRule();
    final context = _MockRuleContext();
    final visitor = Visitor(rule, context);

    // Find the ListView node
    final listView = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<InstanceCreationExpression>() // Row
        .expand((e) => e.argumentList.arguments)
        .whereType<NamedExpression>()
        .where((e) => e.name.label.name == 'children')
        .expand((e) => (e.expression as ListLiteral).elements)
        .whereType<InstanceCreationExpression>()
        .firstWhere((e) => e.constructorName.type.name.lexeme == 'ListView');

    visitor.visitInstanceCreationExpression(listView);

    expect(rule.reportedNodes, hasLength(1));
    expect(rule.reportedNodes.first, equals(listView));
  });

  test('Vertical ListView inside Row does not report lint', () {
    final code = '''
      import 'package:flutter/material.dart';

      void main() {
        new Row(
          children: [
            new ListView(),
          ],
        );
      }
    ''';

    final result = parseString(content: code);

    final rule = TestRule();
    final context = _MockRuleContext();
    final visitor = Visitor(rule, context);

    // Find the ListView node
    final listView = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<InstanceCreationExpression>() // Row
        .expand((e) => e.argumentList.arguments)
        .whereType<NamedExpression>()
        .where((e) => e.name.label.name == 'children')
        .expand((e) => (e.expression as ListLiteral).elements)
        .whereType<InstanceCreationExpression>()
        .firstWhere((e) => e.constructorName.type.name.lexeme == 'ListView');

    visitor.visitInstanceCreationExpression(listView);

    expect(rule.reportedNodes, isEmpty);
  });
}

class TestRule extends ViewportBoundedHeightRule {
  final List<AstNode> reportedNodes = [];

  @override
  void reportAtNode(
    AstNode? node, {
    List<Object>? arguments,
    List<Object>? contextMessages,
  }) {
    if (node != null) {
      reportedNodes.add(node);
    }
  }
}

class _MockRuleContext implements RuleContext {
  @override
  bool get isInLibDir => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

@reflectiveTest
class ViewportBoundedHeightRuleTest extends AnalysisRuleTest {
  @override
  String get analysisRule => ViewportBoundedHeightRule().name;

  @override
  bool get addFlutterPackageDep => true;

  /// Ensure we're not run in the test dir.
  @override
  String get testPackageRootPath => '$workspaceRootPath/lib';

  Future<void> test_vertical_listview_inside_row() async {
    await assertNoDiagnostics(r'''
import 'package:flutter/widgets.dart';

void main() {
  Row(children: [
    ListView(),
  ]);
}
''');
  }
}
