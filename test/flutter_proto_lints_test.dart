import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_proto_lints/src/bounded_viewport_rule.dart';
import 'package:flutter_proto_lints/src/wide_gamut_fixes.dart';
import 'package:test/test.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  // TODO: Enable once analyzer_testing supports Flutter tests.
  // defineReflectiveSuite(() {
  //   defineReflectiveTests(BoundedViewportTest);
  //   defineReflectiveTests(AvoidColorWithOpacityTest);
  // });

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
    final visitor = BoundedViewportVisitor(rule, context);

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
    final visitor = BoundedViewportVisitor(rule, context);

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
    final visitor = BoundedViewportVisitor(rule, context);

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
    final visitor = BoundedViewportVisitor(rule, context);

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

  test('Color.withOpacity reports lint', () {
    final code = '''
      import 'dart:ui';
      
      void main() {
        new Color(0).withOpacity(0.5);
      }
    ''';

    final result = parseString(content: code);

    final rule = TestAvoidColorWithOpacityRule();
    final context = _MockRuleContext();
    final visitor = AvoidColorWithOpacityVisitor(rule, context);

    // Find the withOpacity invocation
    final methodInvocation = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<MethodInvocation>()
        .firstWhere((e) => e.methodName.name == 'withOpacity');

    visitor.visitMethodInvocation(methodInvocation);

    expect(rule.reportedNodes, hasLength(1));
    expect(rule.reportedNodes.first, equals(methodInvocation.methodName));
  });

  test('Colors.red.withOpacity reports lint', () {
    final code = '''
      import 'package:flutter/material.dart';
      
      void main() {
        Colors.red.withOpacity(0.5);
      }
    ''';

    final result = parseString(content: code);

    final rule = TestAvoidColorWithOpacityRule();
    final context = _MockRuleContext();
    final visitor = AvoidColorWithOpacityVisitor(rule, context);

    // Find the withOpacity invocation
    final methodInvocation = result.unit.declarations
        .whereType<FunctionDeclaration>()
        .map((d) => d.functionExpression.body)
        .whereType<BlockFunctionBody>()
        .expand((b) => b.block.statements)
        .whereType<ExpressionStatement>()
        .map((e) => e.expression)
        .whereType<MethodInvocation>()
        .firstWhere((e) => e.methodName.name == 'withOpacity');

    visitor.visitMethodInvocation(methodInvocation);

    expect(rule.reportedNodes, hasLength(1));
    expect(rule.reportedNodes.first, equals(methodInvocation.methodName));
  });
}

class TestAvoidColorWithOpacityRule extends AvoidColorWithOpacityRule {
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

class TestRule extends BoundedViewportRule {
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
class BoundedViewportRuleTest extends AnalysisRuleTest {
  @override
  String get analysisRule => BoundedViewportRule().name;

  @override
  bool get addFlutterPackageDep => true;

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

@reflectiveTest
class AvoidColorWithOpacityTest extends AnalysisRuleTest {
  @override
  String get analysisRule => AvoidColorWithOpacityRule().name;

  @override
  bool get addFlutterPackageDep => true;

  Future<void> test_color_with_opacity() async {
    await assertDiagnostics(
      r'''
import 'dart:ui';

void main() {
  Color(0).withOpacity(0.5);
}
''',
      [lint(40, 11)],
    );
  }

  Future<void> test_color_with_opacity_flutter() async {
    await assertDiagnostics(
      r'''
import 'package:flutter/material.dart';

void main() {
  Colors.red.withOpacity(0.5);
}
''',
      [lint(56, 11)],
    );
  }

  Future<void> test_other_with_opacity() async {
    await assertNoDiagnostics(r'''
class A {
  void withOpacity(double d) {}
}

void main() {
  A().withOpacity(0.5);
}
''');
  }
}
