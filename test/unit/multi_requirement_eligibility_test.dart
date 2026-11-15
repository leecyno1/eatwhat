import 'package:eatwhat_app/v2/core/services/recipe_eligibility.dart';
import 'package:eatwhat_app/v2/features/home/controllers/multi_requirement_composer.dart';
import 'package:flutter_test/flutter_test.dart';

/// 端到端边界证明：多人面板合成的忌口词，经结构化约束下发后，能被
/// RecipeEligibility 可靠排除——包括“牛肉”这类不在自由文本否定词表里的
/// 食材。这正是把忌口走结构化、而非仅回填一句文本的原因。
void main() {
  test('多人忌口经结构化约束排除牛肉菜，放行不含忌口的菜', () {
    final result = composeMultiRequirement(const [
      MultiRequirementEntry(dislikes: '牛肉'),
      MultiRequirementEntry(wants: '面条'),
    ]);
    expect(result.partySize, 2);

    final eligibility = RecipeEligibility(
      dietaryRestrictions: result.dislikes,
    );
    final beef = eligibility.evaluate(
      name: '红烧牛肉面',
      ingredients: ['牛肉', '面条'],
    );
    expect(beef.allowed, isFalse);

    final plain = eligibility.evaluate(
      name: '阳春面',
      ingredients: ['面条', '葱'],
    );
    expect(plain.allowed, isTrue);
  });

  test('任一人忌口即整桌排除：第二人的香菜也命中', () {
    final result = composeMultiRequirement(const [
      MultiRequirementEntry(dislikes: '牛肉'),
      MultiRequirementEntry(dislikes: '香菜'),
    ]);
    final eligibility = RecipeEligibility(
      dietaryRestrictions: result.dislikes,
    );
    final cilantro = eligibility.evaluate(
      name: '香菜拌面',
      ingredients: ['香菜', '面条'],
    );
    expect(cilantro.allowed, isFalse);
  });
}
