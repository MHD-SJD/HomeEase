import os

path = r'service_provider/lib/pages/requests.dart'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

text = text.replace('bool _isSkillsMatchedOnly = true;', 'final bool _isSkillsMatchedOnly = true;')
text = text.replace('  int get _matchedCount => _ordersList.where((o) => _getMatchingSkill(o) != null).length;\n', '')

target_1 = """                      Text(
                        'Personal Requests ($_directCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _requestCategory == 'personal'
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],"""

replace_1 = """                      Text(
                        'Personal Requests ($_directCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _requestCategory == 'personal'
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                      if (_directPendingCount > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$_directPendingCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],"""

target_2 = """                      Text(
                        'Customer Posts ($_postsCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _requestCategory == 'posts'
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],"""

replace_2 = """                      Text(
                        'Customer Posts ($_postsCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _requestCategory == 'posts'
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                      if (_postsPendingCount > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$_postsPendingCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],"""

if target_1 in text and target_2 in text:
    text = text.replace(target_1, replace_1)
    text = text.replace(target_2, replace_2)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)
    print("SUCCESS")
else:
    print("TARGET NOT FOUND: target_1 in text =", target_1 in text, ", target_2 in text =", target_2 in text)

