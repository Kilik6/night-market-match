/// 賽季排行榜上的名字：攤位名稱公開前先過濾，不能用或玩家不公開時換成替代名稱。
library;

/// 替代名稱：用玩家 ID 算出固定的組合（同一個人每次都一樣），例如「排隊雞排一哥」。
String substituteName(String uid) {
  const fronts = ['排隊', '深夜', '巷口', '老牌', '人氣', '神祕', '傳說', '路邊', '隔壁', '招牌', '週末', '散步'];
  const foods = ['雞排', '珍奶', '蚵仔煎', '臭豆腐', '滷味', '香腸', '地瓜球', '豆花', '鹽酥雞', '烤玉米', '愛玉', '胡椒餅'];
  const titles = ['一哥', '達人', '老饕', '常客', '王者', '小幫手', '愛好者', '鐵粉'];
  // FNV-1a：每台手機、每次執行算出來都一樣（String.hashCode 不保證）
  var h = 0x811c9dc5;
  for (final c in uid.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return fronts[h % fronts.length] +
      foods[(h ~/ fronts.length) % foods.length] +
      titles[(h ~/ (fronts.length * foods.length)) % titles.length];
}

/// 不能公開的字：髒話、歧視、色情，以及電話、網址、LINE ID 這類聯絡方式。
const _blocked = [
  '幹',
  '靠北',
  '靠杯',
  '靠腰',
  '機掰',
  '雞掰',
  '機八',
  '雞巴',
  '屌',
  '屄',
  '操你',
  '肏',
  '幹你',
  '你娘',
  '娘的',
  '他媽',
  '媽的',
  '去死',
  '智障',
  '白痴',
  '白癡',
  '低能',
  '腦殘',
  '廢物',
  '垃圾',
  '賤',
  '婊',
  '妓',
  '畜生',
  '王八',
  '支那',
  '台巴',
  '426',
  '屁眼',
  '做愛',
  '性交',
  '陰莖',
  '陰道',
  '奶頭',
  '口交',
  '強姦',
  '強暴',
  '色情',
  '援交',
  '約炮',
  '約砲',
  '毒品',
  '大麻',
  'fuck',
  'shit',
  'bitch',
  'dick',
  'pussy',
  'cunt',
  'nigger',
  'nigga',
  'fag',
  'slut',
  'whore',
  'porn',
  'sex',
  'xxx',
];

/// 這個名字可以公開在排行榜上嗎？
bool nameAllowed(String name) {
  // 全形英數轉半形、轉小寫、去掉空白和常見的分隔符號，避免「幹 你」「Ｆｕｃｋ」「f.u.c.k」繞過
  final plain = String.fromCharCodes(name.runes.map((c) => c >= 0xFF01 && c <= 0xFF5E ? c - 0xFEE0 : c))
      .toLowerCase()
      .replaceAll(RegExp(r'[\s._\-~*·・,，。]'), '');
  if (plain.isEmpty) return false;
  if (_blocked.any(plain.contains)) return false;
  // 電話、帳號：連續 5 個以上數字
  if (RegExp(r'\d{5,}').hasMatch(plain)) return false;
  // 網址、LINE ID、IG 帳號
  if (RegExp(r'https?|www|\.(com|net|tw|cc|io|me)|line(id)?|@|ig:|加賴|賴我|私訊').hasMatch(name.toLowerCase())) return false;
  if (RegExp(r'(com|net|tw)$').hasMatch(plain) && RegExp(r'[a-z]{3,}').hasMatch(plain)) return false;
  return true;
}
