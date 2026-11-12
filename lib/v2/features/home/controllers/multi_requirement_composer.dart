/// 多人忌口/想吃的纯合成逻辑：把每个人各自填写的忌口与想吃，合并成
/// 一份共餐约束。不依赖 Flutter / 数据库 / AI，便于单测。
///
/// 共餐语义：任何一人的忌口都整桌排除（并集）；想吃取并集作为正向信号，
/// 与忌口冲突时忌口优先。人数按“有填写内容”的行计。
library;

/// 单个人填写的原始条目。忌口/想吃都是自由文本，允许用顿号、逗号、
/// 空格等分隔多个词，也允许带“不吃/想吃”前缀。
class MultiRequirementEntry {
  const MultiRequirementEntry({this.dislikes = '', this.wants = ''});

  final String dislikes;
  final String wants;

  bool get isEmpty => dislikes.trim().isEmpty && wants.trim().isEmpty;
}

/// 合成结果：既带引擎可直接使用的结构化字段（忌口词、人数），也带一句
/// 自然语言 [text] 回填到首页输入槽，供 AI 与展示使用。[entries] 保留原始
/// 输入，便于再次打开面板编辑。
class MultiRequirementResult {
  const MultiRequirementResult({
    required this.entries,
    required this.dislikes,
    required this.wants,
    required this.partySize,
    required this.text,
  });

  final List<MultiRequirementEntry> entries;
  final List<String> dislikes;
  final List<String> wants;
  final int partySize;
  final String text;

  bool get isEmpty => dislikes.isEmpty && wants.isEmpty;
}

/// 把多人条目合成为一份共餐约束。
MultiRequirementResult composeMultiRequirement(
  List<MultiRequirementEntry> entries,
) {
  final dislikes = <String>[];
  final wants = <String>[];
  final dislikeSet = <String>{};
  final wantSet = <String>{};
  var partySize = 0;

  for (final entry in entries) {
    final personDislikes = _tokenize(entry.dislikes)
        .map(_normalizeDislike)
        .where((token) => token.isNotEmpty)
        .toList();
    final personWants = _tokenize(entry.wants)
        .map(_normalizeWant)
        .where((token) => token.isNotEmpty)
        .toList();
    if (personDislikes.isEmpty && personWants.isEmpty) continue;
    partySize++;
    for (final token in personDislikes) {
      if (dislikeSet.add(token)) dislikes.add(token);
    }
    for (final token in personWants) {
      if (wantSet.add(token)) wants.add(token);
    }
  }

  // 想吃与忌口冲突时忌口优先：任何一人忌口即整桌排除。
  wants.removeWhere(dislikeSet.contains);

  return MultiRequirementResult(
    entries: List<MultiRequirementEntry>.unmodifiable(entries),
    dislikes: List<String>.unmodifiable(dislikes),
    wants: List<String>.unmodifiable(wants),
    partySize: partySize,
    text: _composeText(dislikes, wants, partySize),
  );
}

/// 按常见中英文分隔符切词：顿号、逗号、分号、斜杠、空格，以及“和/及/与”。
List<String> _tokenize(String raw) {
  return raw
      .split(RegExp(r'[、，,;；/\s和及与]+'))
      .map((token) => token.trim())
      .where((token) => token.isNotEmpty)
      .toList();
}

/// 剥掉忌口前缀/后缀，得到裸食材词，和 RecipeEligibility 的归一化对齐。
String _normalizeDislike(String token) {
  return token
      .trim()
      .replaceFirst(RegExp(r'^(?:不要|不吃|不喝|不含|避免|忌口[:：]?|无)'), '')
      .replaceFirst(RegExp(r'(?:过敏|不耐受|忌口)$'), '')
      .trim();
}

/// 剥掉想吃前缀，避免合成出“想吃想吃面条”。
String _normalizeWant(String token) {
  return token.trim().replaceFirst(RegExp(r'^(?:想吃|想要|来点|来|想|要)'), '').trim();
}

/// 合成自然语言：人数 + 不吃X + 想吃Y。人数用“N人”以便引擎解析，
/// 忌口用“不吃X、Y”，想吃用“想吃X、Y”。结构化忌口/人数另行下发，
/// 不依赖这句文本的字面解析。
String _composeText(List<String> dislikes, List<String> wants, int partySize) {
  final parts = <String>[
    if (partySize > 0) '$partySize人',
    if (dislikes.isNotEmpty) '不吃${dislikes.join('、')}',
    if (wants.isNotEmpty) '想吃${wants.join('、')}',
  ];
  return parts.join('，');
}
