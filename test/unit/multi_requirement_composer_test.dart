import 'package:eatwhat_app/v2/features/home/controllers/multi_requirement_composer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('composeMultiRequirement', () {
    test('空输入产出空结果，不报人数', () {
      final result = composeMultiRequirement(const []);
      expect(result.isEmpty, isTrue);
      expect(result.partySize, 0);
      expect(result.dislikes, isEmpty);
      expect(result.wants, isEmpty);
      expect(result.text, '');
    });

    test('单人忌口与想吃合成自然语言并计一人', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(dislikes: '牛肉、香菜', wants: '面条'),
      ]);
      expect(result.dislikes, ['牛肉', '香菜']);
      expect(result.wants, ['面条']);
      expect(result.partySize, 1);
      expect(result.text, '1人，不吃牛肉、香菜，想吃面条');
    });

    test('多人忌口取并集去重，想吃取并集，人数按填写行计', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(dislikes: '牛肉', wants: '面条'),
        MultiRequirementEntry(dislikes: '牛肉、辣', wants: '米饭'),
      ]);
      expect(result.dislikes, ['牛肉', '辣']);
      expect(result.wants, ['面条', '米饭']);
      expect(result.partySize, 2);
      expect(result.text, '2人，不吃牛肉、辣，想吃面条、米饭');
    });

    test('共餐语义：任一人忌口即整桌排除，想吃与忌口冲突时忌口优先', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(wants: '辣、面条'),
        MultiRequirementEntry(dislikes: '辣'),
      ]);
      expect(result.dislikes, ['辣']);
      expect(result.wants, ['面条']);
      expect(result.partySize, 2);
    });

    test('归一化：剥掉忌口/想吃的前缀，避免合成重复词', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(dislikes: '不吃牛肉', wants: '想吃面条'),
      ]);
      expect(result.dislikes, ['牛肉']);
      expect(result.wants, ['面条']);
      expect(result.text, '1人，不吃牛肉，想吃面条');
    });

    test('空白行不计人数', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(),
        MultiRequirementEntry(dislikes: '香菜'),
        MultiRequirementEntry(),
      ]);
      expect(result.partySize, 1);
      expect(result.dislikes, ['香菜']);
    });

    test('多种分隔符都能切词', () {
      final result = composeMultiRequirement(const [
        MultiRequirementEntry(dislikes: '牛肉，香菜 辣/花生'),
      ]);
      expect(result.dislikes, ['牛肉', '香菜', '辣', '花生']);
    });

    test('保留原始条目以便再次编辑', () {
      const entries = [
        MultiRequirementEntry(dislikes: '牛肉', wants: '面条'),
      ];
      final result = composeMultiRequirement(entries);
      expect(result.entries, entries);
    });
  });
}
