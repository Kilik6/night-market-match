import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('zh')];

  /// 小吃名稱，id 是 night_market_data.dart 的 Food.id
  ///
  /// In zh, this message translates to:
  /// **'{id, select, chicken_cutlet{雞排} bubble_tea{珍珠奶茶} oyster_omelette{蚵仔煎} grilled_squid{烤魷魚} xiaolongbao{小籠包} beef_noodles{牛肉麵} tanghulu{糖葫蘆} grilled_corn{烤玉米} mango_ice{芒果冰} sausage_bun{大腸包小腸} sweet_potato_balls{地瓜球} tea_egg{茶葉蛋} heilun{黑輪} fried_shrimp{炸蝦} soft_serve{霜淇淋} meat_skewer{烤肉串} egg_cake{雞蛋糕} pudding{布丁} papaya_milk{木瓜牛奶} rice_roll{飯糰} stinky_tofu{臭豆腐} oyster_vermicelli{蚵仔麵線} pepper_bun{胡椒餅} wheel_cake{車輪餅} douhua{豆花} gua_bao{刈包} tangyuan{湯圓} aiyu{愛玉} zongzi{粽子} mooncake{月餅} other{}}'**
  String foodName(String id);

  /// 小吃圖鑑介紹
  ///
  /// In zh, this message translates to:
  /// **'{id, select, chicken_cutlet{夜市人氣王，炸得酥脆再撒上胡椒鹽，有些攤位的雞排比臉還大。} bubble_tea{1980 年代誕生於台灣的手搖飲，Q 彈的粉圓現在紅遍全世界。} oyster_omelette{鮮蚵加上地瓜粉漿和雞蛋煎成，淋上甜辣醬是經典吃法。} grilled_squid{刷上醬料在炭火上烤，還沒走到攤位就先聞到香味。} xiaolongbao{薄皮裡包著鮮肉和湯汁，咬開前要小心燙口。} beef_noodles{紅燒或清燉的湯頭配上大塊牛肉，是台灣代表性的麵食。} tanghulu{水果裹上一層薄薄的糖衣，咬下去又脆又酸甜。} grilled_corn{一邊烤一邊刷上特製醬料，帶點焦香是好吃的關鍵。} mango_ice{綿密的冰品鋪上大塊芒果，是台灣夏天最受歡迎的甜點。} sausage_bun{用糯米腸當麵包夾住台式香腸，再加上蒜片和酸菜。} sweet_potato_balls{用剪刀壓一壓就會膨起來，外酥內 Q，一口一顆剛剛好。} tea_egg{用茶葉和滷料慢慢浸煮，蛋白上有漂亮的大理石紋路。} heilun{源自日本關東煮的魚漿製品，沾上甜辣醬，冬天吃特別暖。} fried_shrimp{裹粉炸得金黃酥脆，連蝦殼都能一起吃下去。} soft_serve{綿密的口感在夜市很受歡迎，常見牛奶和抹茶口味。} meat_skewer{肉串烤得滋滋作響，撒上孜然或胡椒粉一起吃。} egg_cake{用各種造型的模具烤成小蛋糕，外皮香、裡面鬆軟。} pudding{滑嫩的雞蛋布丁配上焦糖，有些攤位還會現場烤。} papaya_milk{新鮮木瓜和牛奶打成的飲品，是夜市常見的果汁攤招牌。} rice_roll{糯米包著油條、肉鬆和菜脯，台式飯糰一個就很有飽足感。} stinky_tofu{聞起來臭、吃起來香，炸得外酥內嫩，配上台式泡菜最對味。} oyster_vermicelli{紅麵線煮成濃稠的湯，加上鮮蚵或大腸，再淋烏醋和蒜泥。} pepper_bun{貼在炭爐壁上烤的酥皮餅，裡面是滿滿胡椒味的豬肉和青蔥，小心燙口。} wheel_cake{圓圓的像車輪，常見紅豆和奶油口味，各地叫法不一樣，常吵成話題。} douhua{嫩嫩的豆花淋上黑糖水，加花生、粉圓，冬天吃熱的、夏天吃冰的。} gua_bao{白白的饅頭皮夾滷五花肉、酸菜和花生粉，有人叫它台灣漢堡。} tangyuan{冬至和元宵都要吃，粉紅和白色的小湯圓泡在甜湯裡，象徵團圓。} aiyu{用愛玉子搓洗出來的果凍，加檸檬汁和冰塊，夏天消暑第一名。} zongzi{端午節的應景美食，竹葉包著糯米、滷肉、蛋黃和花生，綁成一串一串。} mooncake{中秋節一定要吃，酥皮裡包蓮蓉或豆沙，切開還有鹹蛋黃。} other{}}'**
  String foodDescription(String id);

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'初逛夜市'**
  String get achievement01;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'通過第 1 攤'**
  String get achievement02;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊高手'**
  String get achievement03;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'在大胃王達成 5 連擊'**
  String get achievement04;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'零失誤'**
  String get achievement05;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'一局完全沒翻錯就過關'**
  String get achievement06;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'火眼金睛'**
  String get achievement07;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'累積零失誤過關 10 次'**
  String get achievement08;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'小有名氣'**
  String get achievement09;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'累積 10 顆星'**
  String get achievement10;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'愛吃鬼'**
  String get achievement11;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集 10 種小吃'**
  String get achievement12;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'小吃通'**
  String get achievement13;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集 20 種小吃'**
  String get achievement14;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市常客'**
  String get achievement15;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'累積過關 50 次'**
  String get achievement16;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'全台走透透'**
  String get achievement17;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'通過全部 18 攤'**
  String get achievement18;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市之神'**
  String get achievement19;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'54 顆星全部拿到'**
  String get achievement20;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'開吃！'**
  String get achievement21;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'玩完 1 輪夜市大胃王'**
  String get achievement22;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'吃飽飽'**
  String get achievement23;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王單輪 50000 分'**
  String get achievement24;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'越吃越順'**
  String get achievement25;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王單輪 100000 分'**
  String get achievement26;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'吃不停'**
  String get achievement27;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王單輪吃 200 組'**
  String get achievement28;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王常客'**
  String get achievement29;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'累積玩 20 輪夜市大胃王'**
  String get achievement30;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市饕客'**
  String get achievement31;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王單輪 200000 分'**
  String get achievement32;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'三天不缺席'**
  String get achievement33;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰連續 3 天'**
  String get achievement34;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'一週打卡'**
  String get achievement35;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰連續 7 天'**
  String get achievement36;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'兩週老主顧'**
  String get achievement37;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰連續 14 天'**
  String get achievement38;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'月光常客'**
  String get achievement39;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰連續 30 天'**
  String get achievement40;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'配對 30 組小吃'**
  String get achievement41;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'配對 100 組小吃'**
  String get achievement42;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'在大胃王達成 1 次 5 連擊'**
  String get achievement43;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'使用 2 次道具'**
  String get achievement44;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'轉 2 次夜市轉盤'**
  String get achievement45;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'挑戰 1 次每日挑戰'**
  String get achievement46;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'把桌上全部吃光 3 次'**
  String get achievement47;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'進入 2 次大胃王時間'**
  String get achievement48;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'過關 3 次'**
  String get achievement49;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'拿到 1 次三星'**
  String get achievement50;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'零失誤過關 1 次'**
  String get achievement51;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'玩 2 輪夜市大胃王'**
  String get achievement52;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王單輪 10000 分'**
  String get achievement53;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'紅燈籠'**
  String get skin01;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'夜'**
  String get skin02;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'招財金'**
  String get skin03;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'福'**
  String get skin04;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'夜空藍'**
  String get skin05;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'摸麻將'**
  String get skin06;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'發'**
  String get skin07;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'戳戳樂'**
  String get skin08;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'撈金魚'**
  String get skin09;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'射氣球'**
  String get skin10;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'套圈圈'**
  String get skin11;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市燈會'**
  String get skin12;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'開張大吉'**
  String get skin13;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'開'**
  String get skin14;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'全台走透透'**
  String get skin15;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市之神'**
  String get skin16;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'神'**
  String get skin17;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'饕客'**
  String get skin18;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'饕'**
  String get skin19;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'月光常客'**
  String get skin20;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get skin21;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'小吃王'**
  String get skin22;

  /// card_skins.dart
  ///
  /// In zh, this message translates to:
  /// **'火眼金睛'**
  String get skin23;

  /// No description provided for @skinBoba.
  ///
  /// In zh, this message translates to:
  /// **'珍珠奶茶'**
  String get skinBoba;

  /// No description provided for @skinFireworks.
  ///
  /// In zh, this message translates to:
  /// **'夜市煙火'**
  String get skinFireworks;

  /// No description provided for @skinFriedChicken.
  ///
  /// In zh, this message translates to:
  /// **'鹹酥雞'**
  String get skinFriedChicken;

  /// No description provided for @skinPinball.
  ///
  /// In zh, this message translates to:
  /// **'彈珠台'**
  String get skinPinball;

  /// No description provided for @skinClaw.
  ///
  /// In zh, this message translates to:
  /// **'夾娃娃'**
  String get skinClaw;

  /// No description provided for @skinNeon.
  ///
  /// In zh, this message translates to:
  /// **'霓虹招牌'**
  String get skinNeon;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊加倍日'**
  String get challenge01;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊上限從 ×5 提高到 ×10'**
  String get challenge02;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'快手日'**
  String get challenge03;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'上菜只翻開 1 秒，眼明手快！'**
  String get challenge04;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'吃光日'**
  String get challenge05;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光的獎勵 ×3'**
  String get challenge06;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆休假日'**
  String get challenge07;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆休假，沒有提示，全靠自己記'**
  String get challenge08;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王日'**
  String get challenge09;

  /// daily_challenge.dart
  ///
  /// In zh, this message translates to:
  /// **'連續配對 3 組就進入大胃王時間'**
  String get challenge10;

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'只差 {pairsLeft} 組就收攤了！'**
  String gear01(Object pairsLeft);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊已經衝到上限 ×{comboCap}！'**
  String gear02(Object comboCap);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'這一局翻錯了 {mistakes} 次！'**
  String gear03(Object mistakes);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'{label}升到 Lv.{next}，'**
  String gear04(Object label, Object next);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'每局時間 +{bonusSecondsValue} 秒'**
  String gear05(Object bonusSecondsValue);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊上限提高到 ×{comboCapValue}，分數更高'**
  String gear06(Object comboCapValue);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣再 +{currentValue}%'**
  String gear07(Object currentValue);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'翻牌記憶多 {previewBonusSecondsValue} 秒，更容易記住'**
  String gear08(Object previewBonusSecondsValue);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'每局第一次翻錯完全不扣連擊'**
  String get gear09;

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'翻錯時連擊只少 1 段，不會歸零'**
  String get gear10;

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光的獎勵再 +{currentValue}%'**
  String gear11(Object currentValue);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆提示的冷卻再少 1 組，卡住時更快拿到提示'**
  String get gear12;

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'（🪙 {cost}，現在就升得起）'**
  String gear13(Object cost);

  /// gear_advice.dart
  ///
  /// In zh, this message translates to:
  /// **'（🪙 {cost}）'**
  String gear14(Object cost);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'放大鏡'**
  String get item01;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'自動配對一組牌'**
  String get item02;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'沙漏'**
  String get item03;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'時間 +10 秒'**
  String get item04;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'護身符'**
  String get item05;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王用：下一次翻錯不會中斷連擊'**
  String get item06;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'招財貓'**
  String get item07;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'這一局金幣 ×1.5'**
  String get item08;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆的帽子'**
  String get item09;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'算盤'**
  String get item10;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'攤車'**
  String get item11;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'老花眼鏡'**
  String get item12;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'保溫便當袋'**
  String get item13;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王背包'**
  String get item14;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆的人情'**
  String get item15;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'（大胃王限定）'**
  String get item16;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'（走透透限定）'**
  String get item17;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'每局時間 +{value} 秒'**
  String item18(Object value);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'過關金幣 +{value}%'**
  String item19(Object value);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'連擊上限 ×{value}'**
  String item20(Object value);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'翻牌記憶 +{previewBonusSecondsValue} 秒'**
  String item21(Object previewBonusSecondsValue);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'翻錯時連擊只少 1 段，每局第一次翻錯不扣'**
  String get item22;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'翻錯時連擊只少 1 段，不會歸零'**
  String get item23;

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王全部吃光的獎勵 +{value}%'**
  String item24(Object value);

  /// items.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王老闆提示的冷卻少 {bossHintCooldownCutValue} 組'**
  String item25(Object bossHintCooldownCutValue);

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'南機場夜市'**
  String get market01;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'台北'**
  String get market02;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'城隍廟夜市'**
  String get market03;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'新竹'**
  String get market04;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'中壢觀光夜市'**
  String get market05;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'桃園'**
  String get market06;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'樂華夜市'**
  String get market07;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'新北'**
  String get market08;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'華西街夜市'**
  String get market09;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'大東夜市'**
  String get market10;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'台南'**
  String get market11;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'文化路夜市'**
  String get market12;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'嘉義'**
  String get market13;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'東大門夜市'**
  String get market14;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'花蓮'**
  String get market15;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'一中街'**
  String get market16;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'台中'**
  String get market17;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'瑞豐夜市'**
  String get market18;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'高雄'**
  String get market19;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'寧夏夜市'**
  String get market20;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'羅東夜市'**
  String get market21;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'宜蘭'**
  String get market22;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'基隆廟口夜市'**
  String get market23;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'基隆'**
  String get market24;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'花園夜市'**
  String get market25;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'六合夜市'**
  String get market26;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'饒河街夜市'**
  String get market27;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'逢甲夜市'**
  String get market28;

  /// night_market_data.dart
  ///
  /// In zh, this message translates to:
  /// **'士林夜市'**
  String get market29;

  /// main.dart
  ///
  /// In zh, this message translates to:
  /// **'購買完成，商品已經發放囉！'**
  String get app01;

  /// main.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌'**
  String get app02;

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'卡背「{skinIdValue}」'**
  String achievementsScreen01(Object skinIdValue);

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 {reward}'**
  String achievementsScreen02(Object reward);

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'成就 {done} / {achievementsLength}'**
  String achievementsScreen03(Object done, Object achievementsLength);

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{progress} / {target}・獎勵：{reward}'**
  String achievementsScreen04(Object progress, Object target, Object reward);

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已領取'**
  String get achievementsScreen05;

  /// achievements_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'領取'**
  String get achievementsScreen06;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告目前無法播放，請稍後再試'**
  String get daily01;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'轉到 {emoji} {label} ×1！'**
  String daily02(Object emoji, Object label);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'轉到 🪙 {coins}！'**
  String daily03(Object coins);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'免費轉一次'**
  String get daily04;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告再轉一次（今天還剩 {adLeft} 次）'**
  String daily05(Object adLeft);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天的轉盤轉完了，明天再來！'**
  String get daily06;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市轉盤'**
  String get daily07;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'再領一次簽到獎勵，獲得 🪙 {coins}'**
  String daily08(Object coins);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'簽到成功，獲得 🪙 {coins}'**
  String daily09(Object coins);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每天提醒你簽到？'**
  String get daily10;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連續簽到獎勵越來越多。每天晚上 8 點提醒一次，隨時可以在設定裡關掉。'**
  String get daily11;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'不用了'**
  String get daily12;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'好，提醒我'**
  String get daily13;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'月卡今日獎勵，獲得 🪙 {coins}'**
  String daily14(Object coins);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市月卡'**
  String get daily15;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每天 🪙 {monthCardDailyCoins}・還剩 {monthCardDaysLeft} 天'**
  String daily16(Object monthCardDailyCoins, Object monthCardDaysLeft);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'領取'**
  String get daily17;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天已領'**
  String get daily18;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 🪙 {coinsValue}'**
  String daily19(Object coinsValue);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'寶箱打開了！獲得 🪙 {dailyChestCoinsValue} 和 {emoji} {label}'**
  String daily20(Object dailyChestCoinsValue, Object emoji, Object label);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'全部完成寶箱'**
  String get daily21;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'明天再來開新的寶箱'**
  String get daily22;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{claimed} / {total} 個任務已領・🪙 {dailyChestCoins} ＋ {emoji} {label}'**
  String daily23(Object claimed, Object total, Object dailyChestCoins,
      Object emoji, Object label);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已開啟'**
  String get daily24;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告 ×2'**
  String get daily25;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'開啟'**
  String get daily26;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日任務'**
  String get daily27;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連續簽到'**
  String get daily28;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'簽到領 🪙 {checkInRewardsValue}'**
  String daily29(Object checkInRewardsValue);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天已經簽到了'**
  String get daily30;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告再領一次 🪙 {_storeValue}'**
  String daily31(Object _storeValue);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今日任務'**
  String get daily32;

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{progress} / {target}・獎勵 🪙 {coins}'**
  String daily33(Object progress, Object target, Object coins);

  /// daily_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已領取'**
  String get daily34;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王'**
  String get endless01;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰'**
  String get endless02;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆會一直上菜，桌子塞滿就收攤！'**
  String get endless03;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'只有 {dailyTurnLimit} 翻，每一翻都要算準！'**
  String endless04(Object dailyTurnLimit);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'開吃！'**
  String get endless05;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新開始這一輪？'**
  String get endless06;

  /// endless_screen.dart：中途離開或重新開始的確認視窗
  ///
  /// In zh, this message translates to:
  /// **'這一輪 {score} 分、🪙 {coins} 會幫你存好。'**
  String endless07(Object score, Object coins);

  /// endless_screen.dart：中途離開或重新開始的確認視窗，這一輪破紀錄
  ///
  /// In zh, this message translates to:
  /// **'🎉 破紀錄了！{score} 分、🪙 {coins} 會幫你存好。'**
  String endless79(Object score, Object coins);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'繼續吃'**
  String get endless08;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新開始'**
  String get endless09;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'不吃了嗎？'**
  String get endless10;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰一天只能玩一次，現在離開就結束今天的挑戰，以目前的 {score} 分記錄。'**
  String endless11(Object score);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'離開'**
  String get endless12;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告目前無法播放，請稍後再試'**
  String get endless13;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'護身符保住了連擊！'**
  String get endless14;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'不一樣，連擊中斷'**
  String get endless15;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'翻錯 {missesPerPenalty} 次，老闆加菜！{_servedNoteValue}'**
  String endless16(Object missesPerPenalty, Object _servedNoteValue);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'翻錯了！再錯 {missesUntilPenalty} 次老闆就加菜'**
  String endless17(Object missesUntilPenalty);

  /// endless_screen.dart（這次翻牌老闆有上菜）
  ///
  /// In zh, this message translates to:
  /// **'翻錯了！再錯 {missesUntilPenalty} 次老闆就加菜・老闆上菜'**
  String endless17Served(Object missesUntilPenalty);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'又上了 {pairs} 組菜'**
  String endless18(Object pairs);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆偷偷告訴你：這兩張是一對！'**
  String get endless19;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王時間 '**
  String get endless20;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{foodName}！{fever}{lastCombo} 連擊 +{lastPoints}'**
  String endless21(
      Object foodName, Object fever, Object lastCombo, Object lastPoints);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'・老闆上菜'**
  String get endless22;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{head}・收錄圖鑑{served}'**
  String endless23(Object head, Object served);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王時間！接下來 {feverMatches} 組分數 ×{feverMultiplier}'**
  String endless24(Object feverMatches, Object feverMultiplier);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光 +{bonus}！記住新的牌'**
  String endless25(Object bonus);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光 +{bonus}！繼續吃'**
  String endless26(Object bonus);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{dailyTurnLimit} 翻用完，今日挑戰結束！'**
  String endless27(Object dailyTurnLimit);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'桌子塞滿了，吃不下了！'**
  String get endless28;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'護身符生效：下一次翻錯不會中斷連擊'**
  String get endless29;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'招財貓生效：這一輪金幣 ×1.5'**
  String get endless30;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}用完了'**
  String endless31(Object emoji, Object label);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get endless32;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告領 1 個'**
  String get endless33;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 1 個{label}'**
  String endless34(Object label);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'記住位置！'**
  String get endless35;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'分享失敗，請稍後再試'**
  String get endless36;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今日挑戰結束'**
  String get endless37;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'新紀錄！吃飽收攤'**
  String get endless38;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'吃飽收攤'**
  String get endless39;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'吃了 {matches} 組，最高 {bestCombo} 連擊'**
  String endless40(Object matches, Object bestCombo);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光 {allClears} 次'**
  String endless41(Object allClears);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'總分 {score}'**
  String endless42(Object score);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{title}・🔥 連續挑戰 {dailyStreak} 天'**
  String endless43(Object title, Object dailyStreak);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'明天換一盤，再來挑戰！'**
  String get endless44;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新最高分！（原本 {_bestAtStart}）'**
  String endless45(Object _bestAtStart);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'最高分 {endlessBest}'**
  String endless46(Object endlessBest);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 🪙 {coins}'**
  String endless47(Object coins);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🏆 成就達成：{aName}'**
  String endless48(Object aName);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告金幣 ×2'**
  String get endless49;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告喝酸梅湯，收掉 {endlessGameValue} 張'**
  String endless50(Object endlessGameValue);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'再吃一輪'**
  String get endless51;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'回到首頁'**
  String get endless52;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'強化裝備再挑戰'**
  String get endless53;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣 ×2，獲得 🪙 {value}'**
  String endless54(Object value);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'喝了酸梅湯，桌上收掉 {endlessGameValue} 張，繼續吃！'**
  String endless55(Object endlessGameValue);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今日規則：{title}'**
  String endless56(Object title);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{description}・不能用道具'**
  String endless57(Object description);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'走透透用'**
  String get endless58;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已用'**
  String get endless59;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'偷看'**
  String get endless60;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告'**
  String get endless61;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get endless62;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天每日挑戰的最高分'**
  String get endless63;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'最高分'**
  String get endless64;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'排行榜'**
  String get endless65;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🔥 大胃王時間 ×{feverMultiplier}・{combo} 連擊・剩 {feverLeft} 組'**
  String endless66(Object feverMultiplier, Object combo, Object feverLeft);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'×{combo} 連擊'**
  String endless67(Object combo);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'桌面'**
  String get endless68;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'剩 {left} 翻'**
  String endless69(Object left);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'再翻 {turnsUntilServe} 次上菜'**
  String endless70(Object turnsUntilServe);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{combo} 連擊'**
  String endless71(Object combo);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'要收攤了嗎？'**
  String get endless72;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'這輪的 🪙 {coins} 會直接發給你。'**
  String endless73(Object coins);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'再看看'**
  String get endless74;

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'還可以喝酸梅湯，收掉 {count} 張繼續吃'**
  String endless75(Object count);

  /// endless_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'收攤回首頁'**
  String get endless76;

  /// game_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'關閉'**
  String get widgets05;

  /// food_guide_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'關閉'**
  String get foodGuide01;

  /// food_guide_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'小吃圖鑑 {foundLength} / {foodsLength}'**
  String foodGuide02(Object foundLength, Object foodsLength);

  /// food_guide_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'尚未收錄'**
  String get foodGuide03;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'翻兩張一樣的小吃就能配對'**
  String get game01;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'倒數結束就會蓋牌'**
  String get game02;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新開始這一攤？'**
  String get game03;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'這一局的進度不會保存。'**
  String get game04;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'繼續玩'**
  String get game05;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新開始'**
  String get game06;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'離開這一攤？'**
  String get game07;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'離開'**
  String get game08;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告目前無法播放，請稍後再試'**
  String get game09;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'不一樣，記住位置再試試'**
  String get game11;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已滿星'**
  String get game12;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{foodName}，配對成功'**
  String game13(Object foodName);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{head}・收錄圖鑑'**
  String game14(Object head);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'時間 +{hourglassSeconds} 秒'**
  String game16(Object hourglassSeconds);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'招財貓生效：這一局金幣 ×1.5'**
  String get game18;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}用完了'**
  String game19(Object emoji, Object label);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get game20;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告領 1 個'**
  String get game21;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 1 個{label}'**
  String game22(Object label);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'記住位置！'**
  String get game23;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'收攤！{levelName}完成'**
  String game24(Object levelName);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'剩餘 {timeLeft} 秒，用了 {steps} 步'**
  String game25(Object timeLeft, Object steps);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 🪙 {earned}'**
  String game26(Object earned);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'星數進步了！獲得 🪙 {earned}'**
  String game27(Object earned);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'星數沒有超過之前的 {stars} 顆，這次沒有金幣'**
  String game28(Object stars);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'這一攤已經拿滿 3 顆星，重玩沒有金幣'**
  String get game29;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'恭喜逛完所有夜市！'**
  String get game30;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🏆 成就達成：{aName}'**
  String game31(Object aName);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告，金幣 ×2'**
  String get game32;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'前往下一攤：{_levelIndexValue}'**
  String game33(Object _levelIndexValue);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'再玩一次'**
  String get game34;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'回到夜市列表'**
  String get game35;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣 ×2，獲得 🪙 {coins}'**
  String game36(Object coins);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'時間到了'**
  String get game37;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'還差 {pairsLeft} 組就收攤了'**
  String game38(Object pairsLeft);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告 +{reviveSeconds} 秒繼續'**
  String game39(Object reviveSeconds);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新開始這一攤'**
  String get game40;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'強化裝備再挑戰'**
  String get game41;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'多 {reviveSeconds} 秒，加油！'**
  String game42(Object reviveSeconds);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已用'**
  String get game43;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'偷看'**
  String get game44;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告'**
  String get game45;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get game46;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'第 {value} 攤・{city}'**
  String game47(Object value, Object city);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'時間'**
  String get game48;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已用步數'**
  String get game49;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'大胃王用'**
  String get game50;

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，前往下一攤'**
  String game51(Object coins);

  /// game_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，回到夜市列表'**
  String game52(Object coins);

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'買金幣'**
  String get home01;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告領金幣'**
  String get home02;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'最高分 {endlessBest}'**
  String home03(Object endlessBest);

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'無盡挑戰，吃越多分越高'**
  String get home04;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天 {dailyChallengeBest} 分'**
  String home05(Object dailyChallengeBest);

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市走透透'**
  String get home06;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'第 {value} 攤・{latestName}'**
  String home07(Object value, Object latestName);

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市商店'**
  String get home08;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日任務'**
  String get home09;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'成就'**
  String get home10;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集'**
  String get home11;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'玩法說明'**
  String get home12;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'設定'**
  String get home13;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天的每日挑戰已經玩過了，明天換一盤再來！'**
  String get home14;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌'**
  String get home15;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'逛遍台灣夜市，記住每一攤的小吃'**
  String get home16;

  /// home_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'珍珠奶茶'**
  String get home17;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'玩法說明'**
  String get howTo01;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'基本玩法'**
  String get howTo02;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每一局開始時，所有卡牌會先翻開 {previewMemorizeSeconds} 秒讓你記住位置，倒數結束蓋回去後才開始計時。'**
  String howTo03(Object previewMemorizeSeconds);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'一次翻開兩張牌，是同一種小吃就配對成功。'**
  String get howTo04;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'不一樣的話牌會蓋回去，記住每張牌的位置是過關的關鍵。'**
  String get howTo05;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連續配對成功會累積連擊，每組得分 {points} × 連擊（最高 ×{combo}），翻錯就中斷連擊。'**
  String howTo06(Object points, Object combo);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市走透透'**
  String get howTo07;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'從南機場夜市逛到士林夜市，共 {levelsLength} 攤，越後面時間越緊。'**
  String howTo08(Object levelsLength);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'在時間內把牌全部配完就過關，並解鎖下一攤。'**
  String get howTo09;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'剩下超過一半的時間拿 3 顆星、超過 1/4 拿 2 顆星，其餘 1 顆星。翻兩張算 1 步，步數沒有上限，可以挑戰用最少步過關。'**
  String get howTo10;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'過關金幣是每組 {one}／{two}／{three} 枚（1／2／3 顆星）。重玩同一攤時，星數進步才有金幣，而且只補差額。'**
  String howTo11(Object one, Object two, Object three);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王'**
  String get howTo12;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'沒有時間限制，可以慢慢想。桌子有 {capacity} 個位子，開局先上一組菜並翻開讓你記。'**
  String howTo13(Object capacity);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆會一直上菜：每翻一次牌，上菜進度就前進一點，新菜是蓋著上桌的；吃得越多，上得越快。'**
  String get howTo14;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每翻錯 {missesPerPenalty} 次，老闆會多加一組菜。要上菜時桌子已經塞滿，就吃不下收攤了，挑戰最高分。'**
  String howTo15(Object missesPerPenalty);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連續配對 {feverAt} 組進入「大胃王時間」，接下來 {feverMatches} 組分數 ×{feverMultiplier}，翻錯就結束。'**
  String howTo16(Object feverAt, Object feverMatches, Object feverMultiplier);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'把桌上全部吃光有獎勵（第幾次吃光 × {allClearBonus} 分），下一波菜會一次上好幾組並翻開讓你記。'**
  String howTo17(Object allClearBonus);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連續翻錯 {bossHintAfterMisses} 次，老闆會偷偷亮出一組對子；提示過後要再配對 {bossHintCooldownMatches} 組才會再提示。'**
  String howTo18(Object bossHintAfterMisses, Object bossHintCooldownMatches);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'桌子塞滿時可以看廣告「喝酸梅湯」，收掉 {endlessGameValue} 張牌繼續吃，每輪一次。'**
  String howTo19(Object endlessGameValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣是分數 ÷ {scorePerCoin}；超過 10 萬分的部分 ÷ 400、超過 30 萬分的部分 ÷ 1000。'**
  String howTo20(Object scorePerCoin);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'道具'**
  String get howTo21;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}：{description}'**
  String howTo22(Object emoji, Object label, Object description);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每一局每種道具只能用一次。用完了可以在商店買，或在遊戲中看廣告免費領 1 個。沙漏是加時間的，只能在夜市走透透用；護身符是保住連擊的，只能在大胃王用。'**
  String get howTo23;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'裝備'**
  String get howTo24;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'在商店用金幣升級，效果永久有效；標示「大胃王限定」或「走透透限定」的只在那個模式有效果。'**
  String get howTo25;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}{modeTag}：每升一級，每局時間 +{gearEffectsValue} 秒。'**
  String howTo26(
      Object emoji, Object label, Object modeTag, Object gearEffectsValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}：每升一級，金幣 +{coinMultiplierValue}%。'**
  String howTo27(Object emoji, Object label, Object coinMultiplierValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}（大胃王限定）：每升一級，連擊上限 +{gearEffectsValue}。'**
  String howTo28(Object emoji, Object label, Object gearEffectsValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}：每升一級，翻牌記憶時間 +{gearEffectsValue} 秒。'**
  String howTo29(Object emoji, Object label, Object gearEffectsValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}（大胃王限定）：Lv.1 翻錯時連擊只少 1 段、不會歸零；Lv.2 每局第一次翻錯完全不扣。'**
  String howTo30(Object emoji, Object label);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}（大胃王限定）：每升一級，全部吃光的獎勵 +{clearBonusMultiplierValue}%。'**
  String howTo31(Object emoji, Object label, Object clearBonusMultiplierValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{emoji} {label}（大胃王限定）：每升一級，老闆提示的冷卻少 {gearEffectsValue} 組。'**
  String howTo32(Object emoji, Object label, Object gearEffectsValue);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告的獎勵'**
  String get howTo33;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'👀 偷看：所有牌翻開 2 秒，每局一次。'**
  String get howTo34;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'⏳ 時間到了：看廣告多 {reviveSeconds} 秒繼續，每局一次。'**
  String howTo35(Object reviveSeconds);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🪙 走透透過關：看廣告金幣 ×2。'**
  String get howTo36;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'更多獎勵'**
  String get howTo37;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日任務：每天 {dailyTaskCount} 個任務，走透透、大胃王、每日挑戰和轉盤都有，完成就能領金幣；連續簽到獎勵越來越多。任務和簽到都可以看廣告多領一次。'**
  String howTo38(Object dailyTaskCount);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市轉盤：每天免費轉一次，看廣告每天最多再轉 3 次，抽金幣或道具。'**
  String get howTo39;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰：一天只能玩一次，大家吃同一盤、都只有 {dailyTurnLimit} 翻，翻完就結束。每天還有一條特殊規則（連擊加倍、快手、吃光獎勵 ×3、老闆休假、大胃王日輪流）。為了公平不能用道具和裝備加成；中途離開以當下分數記錄。連續每天挑戰有成就獎勵，30 天送限定卡背。'**
  String howTo40(Object dailyTurnLimit);

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'成就：達成條件領金幣，部分成就送限定卡背。'**
  String get howTo41;

  /// how_to_play_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集：配對過的小吃、撈到的金魚、賺到的金幣收藏都會收錄，看看每一樣的介紹。'**
  String get howTo42;

  /// level_select_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'選擇夜市'**
  String get levelSelect01;

  /// level_select_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'先通過「{iValue}」才能解鎖'**
  String levelSelect02(Object iValue);

  /// level_select_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{levelValue} 張牌・{seconds} 秒'**
  String levelSelect03(Object levelValue, Object seconds);

  /// licenses_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'開源授權'**
  String get licenses01;

  /// licenses_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌使用了以下開源軟體，感謝這些作者。點選套件可以看授權全文。'**
  String get licenses02;

  /// licenses_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{textsLength} 份授權'**
  String licenses03(Object textsLength);

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'沒有通知權限，請到手機的「設定」允許夜市翻牌傳送通知'**
  String get settings01;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重置遊戲進度？'**
  String get settings02;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣、解鎖的夜市、星數和買過的卡背都會清除，而且無法復原。音樂和音效設定會保留。'**
  String get settings03;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get settings04;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get settings05;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已重置遊戲進度'**
  String get settings06;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'設定'**
  String get settings07;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'聲音與震動'**
  String get settings08;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'背景音樂'**
  String get settings09;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'音效'**
  String get settings10;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'震動'**
  String get settings11;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'配對成功時震一下'**
  String get settings12;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get settings13;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每日提醒'**
  String get settings14;

  /// settings_screen.dart（有開放儲值）
  ///
  /// In zh, this message translates to:
  /// **'晚上 8 點提醒簽到、轉盤和月卡，一天最多一則'**
  String get settings15;

  /// settings_screen.dart（還沒開放儲值）
  ///
  /// In zh, this message translates to:
  /// **'晚上 8 點提醒簽到和轉盤，一天最多一則'**
  String get settings15NoShop;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買'**
  String get settings16;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'恢復購買'**
  String get settings17;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已永久移除廣告'**
  String get settings18;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'換手機後拿回「永久移除廣告」'**
  String get settings19;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'隱私權'**
  String get settings20;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告隱私權設定'**
  String get settings21;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重新選擇是否同意個人化廣告'**
  String get settings22;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'遊戲資料'**
  String get settings23;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'重置遊戲進度'**
  String get settings24;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'關於'**
  String get settings25;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get settings26;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'開源授權'**
  String get settings27;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'聯絡我們'**
  String get settingsContact;

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'問題回報、意見、檢舉都可以寫信給我們'**
  String get settingsContactHint;

  /// settings_screen.dart：寄信的主旨
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌 意見回饋'**
  String get settingsContactSubject;

  /// settings_screen.dart：寄信內文，上面留空給玩家寫
  ///
  /// In zh, this message translates to:
  /// **'\n\n\n——\n版本：{version}\n系統：{system}'**
  String settingsContactBody(String version, String system);

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'這支手機沒有設定寄信 App，請寄信到 {email}'**
  String settingsContactFallback(String email);

  /// settings_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'隱私權政策'**
  String get settingsPrivacy;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣不夠，還差 🪙 {_storeValue}'**
  String shop01(Object _storeValue);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'去金幣攤'**
  String get shop02;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'領金幣'**
  String get shop03;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'付款處理中，完成後會自動發放'**
  String get shop04;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買沒有完成，沒有扣款，請稍後再試'**
  String get shop05;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'連不上商店，請檢查網路後再試一次'**
  String get shop06;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'付款處理中…'**
  String get shop07;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買成功，獲得 🪙 {coins}'**
  String shop08(Object coins);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買成功，獲得 🪙 {monthCardInstantCoins}！每天記得到「每日任務」領 🪙 {monthCardDailyCoins}'**
  String shop09(Object monthCardInstantCoins, Object monthCardDailyCoins);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買成功！獲得 🪙 {starterPackCoins}、每種道具各 {starterPackItemsEach} 個和限定卡背'**
  String shop10(Object starterPackCoins, Object starterPackItemsEach);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'新手禮包'**
  String get shop11;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'限購一次'**
  String get shop12;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🪙 {starterPackCoins}・每種道具各 {starterPackItemsEach} 個・限定卡背「{skinName}」'**
  String shop13(
      Object starterPackCoins, Object starterPackItemsEach, Object skinName);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告目前無法播放，請稍後再試'**
  String get shop14;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'獲得 🪙 {coins}'**
  String shop15(Object coins);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告領金幣'**
  String get shop16;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'每次 🪙 {shopAdCoins}・今天還剩 {left} 次'**
  String shop17(Object shopAdCoins, Object left);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'今天的次數用完了，明天再來'**
  String get shop18;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'看廣告'**
  String get shop19;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市月卡'**
  String get shop20;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'最划算'**
  String get shop21;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'馬上得到 🪙 {monthCardInstantCoins}，之後 {monthCardDays} 天每天到「每日任務」領 🪙 {monthCardDailyCoins}，共 🪙 {monthCardTotalCoins}'**
  String shop22(Object monthCardInstantCoins, Object monthCardDays,
      Object monthCardDailyCoins, Object monthCardTotalCoins);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'月卡剩 {daysLeft} 天，現在續購會接在後面'**
  String shop23(Object daysLeft);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'月卡剩 {daysLeft} 天，剩 {monthCardDays} 天以內才能續購'**
  String shop24(Object daysLeft, Object monthCardDays);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已永久移除廣告，謝謝支持！'**
  String get shop25;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'恢復購買中…'**
  String get shop26;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'完成成就「{skinName}」就能獲得'**
  String shop27(Object skinName);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'新手禮包限定卡背，到「金幣攤」分頁看看'**
  String get shop28;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'解鎖「{skinName}」，已經換上了'**
  String shop29(Object skinName);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市商店'**
  String get shop30;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'道具'**
  String get shop31;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'裝備'**
  String get shop32;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'卡背'**
  String get shop33;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣攤'**
  String get shop34;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'請稍候，不要關閉 App'**
  String get shop35;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'{label}（持有 {itemCountValue}）'**
  String shop36(Object label, Object itemCountValue);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已達最高等級'**
  String get shop37;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'下一級：{effectValue}'**
  String shop38(Object effectValue);

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'滿級'**
  String get shop39;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get shop40;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'換上'**
  String get shop41;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🏆 成就獎勵'**
  String get shop42;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'🎁 新手禮包'**
  String get shop43;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'永久移除廣告'**
  String get shop44;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'已購買'**
  String get shop46;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'買金幣'**
  String get shop47;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'購買的金幣、月卡和招牌重置券存在這支手機裡，刪除 App 或換手機後不會保留。「永久移除廣告」換手機後可以按下面的「恢復購買」取回。'**
  String get shop48;

  /// shop_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'恢復購買'**
  String get shop49;

  /// shop_screen.dart 金幣包的加碼比例
  ///
  /// In zh, this message translates to:
  /// **'多送 {percent}%'**
  String shopPackBonus(Object percent);

  /// shop_screen.dart 沒有加碼的金幣包
  ///
  /// In zh, this message translates to:
  /// **'基本方案'**
  String get shopPackBasic;

  /// splash_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌'**
  String get splash01;

  /// splash_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'翻開每一攤的好味道'**
  String get splash02;

  /// splash_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'．'**
  String get splash03;

  /// splash_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'開市囉！'**
  String get splash04;

  /// splash_screen.dart
  ///
  /// In zh, this message translates to:
  /// **'攤位準備中{dotsValue}'**
  String splash05(Object dotsValue);

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'一把零錢'**
  String get purchase01;

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'小紅包'**
  String get purchase02;

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'錢袋'**
  String get purchase03;

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'聚寶盆'**
  String get purchase04;

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'金元寶箱'**
  String get purchase05;

  /// purchase_service.dart
  ///
  /// In zh, this message translates to:
  /// **'老闆的錢櫃'**
  String get purchase06;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'月卡的金幣'**
  String get reminder01;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'簽到獎勵'**
  String get reminder02;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'免費轉盤'**
  String get reminder03;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市開張囉！'**
  String get reminder04;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'今天的{pendingValue}還沒領，快來領！'**
  String reminder05(Object pendingValue);

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'月卡今天的金幣、簽到和免費轉盤都等你來領！'**
  String get reminder06;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'今天的簽到和免費轉盤等你來領，順便挑戰每日挑戰！'**
  String get reminder07;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'每日提醒'**
  String get reminder08;

  /// reminder_service.dart
  ///
  /// In zh, this message translates to:
  /// **'每天提醒還沒領的獎勵'**
  String get reminder09;

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'我在《夜市翻牌》的{title}吃了 {score} 分！你能吃多少？'**
  String share01(Object title, Object score);

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌'**
  String get share02;

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'🎉 新紀錄！'**
  String get share03;

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'吃了 {matches} 組・最高 {bestCombo} 連擊'**
  String share04(Object matches, Object bestCombo);

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'全部吃光 {allClears} 次'**
  String share05(Object allClears);

  /// share_service.dart
  ///
  /// In zh, this message translates to:
  /// **'你能吃多少？'**
  String get share06;

  /// card_widget.dart
  ///
  /// In zh, this message translates to:
  /// **'蓋著的卡片'**
  String get card01;

  /// coin.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣'**
  String get coin01;

  /// game_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'廣告'**
  String get widgets01;

  /// game_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'分享成績'**
  String get widgets02;

  /// game_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'記住所有卡牌！'**
  String get widgets03;

  /// night_scaffold.dart
  ///
  /// In zh, this message translates to:
  /// **'買金幣'**
  String get scaffold01;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'恢復購買？'**
  String get restore01;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'會向商店查詢你買過的永久項目，拿回「永久移除廣告」和新手禮包的限定卡背。\n\n金幣、道具和月卡用掉就沒了，換手機或重裝後無法恢復。'**
  String get restore02;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get restore03;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'恢復'**
  String get restore04;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'金幣攤即將開放，敬請期待'**
  String get restore05;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'已恢復永久移除廣告和限定卡背（金幣、道具和月卡無法恢復）'**
  String get restore06;

  /// restore_dialog.dart
  ///
  /// In zh, this message translates to:
  /// **'沒有可以恢復的永久項目（金幣、道具和月卡無法恢復）'**
  String get restore07;

  /// update_gate.dart
  ///
  /// In zh, this message translates to:
  /// **'夜市有新版本囉！'**
  String get update01;

  /// update_gate.dart
  ///
  /// In zh, this message translates to:
  /// **'這個版本已經停止支援，請更新到最新版本再繼續玩。\n\n你的遊戲進度都保存在手機裡，更新後不會不見。'**
  String get update02;

  /// update_gate.dart
  ///
  /// In zh, this message translates to:
  /// **'前往更新'**
  String get update03;

  /// home_screen.dart：金幣旁的排行榜按鈕（螢幕報讀和長按提示）
  ///
  /// In zh, this message translates to:
  /// **'排行榜'**
  String get home18;

  /// home_screen.dart：夜市大胃王票券按鈕右側的撕角上的字
  ///
  /// In zh, this message translates to:
  /// **'開吃'**
  String get home19;

  /// 首頁大胃王招牌下的小木牌：每日挑戰連續天數
  ///
  /// In zh, this message translates to:
  /// **'連續 {days} 天 🔥'**
  String home20(int days);

  /// share_service.dart：每日挑戰文字成績的第一行（日期和當天規則）
  ///
  /// In zh, this message translates to:
  /// **'夜市翻牌 每日挑戰 {month}/{day} {rule}'**
  String share07(int month, int day, Object rule);

  /// share_service.dart：每日挑戰文字成績的分數行
  ///
  /// In zh, this message translates to:
  /// **'🏆 {score} 分｜🍢 {matches} 組｜🔥 最高 {bestCombo} 連擊'**
  String share08(int score, int matches, int bestCombo);

  /// share_service.dart：每日挑戰文字成績最後一行，附下載網站
  ///
  /// In zh, this message translates to:
  /// **'你能贏我嗎？👉 {url}'**
  String share09(Object url);

  /// game_widgets.dart：結算視窗的第二個分享按鈕（分享成績圖）
  ///
  /// In zh, this message translates to:
  /// **'分享圖片'**
  String get widgets04;

  /// daily_screen.dart：買了永久移除廣告，每天可以領金幣的那一列標題
  ///
  /// In zh, this message translates to:
  /// **'移除廣告福利'**
  String get daily35;

  /// daily_screen.dart：領到移除廣告每日金幣的提示
  ///
  /// In zh, this message translates to:
  /// **'移除廣告今日獎勵，獲得 🪙 {coins}'**
  String daily36(Object coins);

  /// daily_screen.dart：移除廣告每日金幣那一列的說明
  ///
  /// In zh, this message translates to:
  /// **'每天 🪙 {coins}・永久有效'**
  String daily37(Object coins);

  /// shop_screen.dart：永久移除廣告的說明（取代 shop45）
  ///
  /// In zh, this message translates to:
  /// **'不再自動跳出插頁廣告，而且每天可以到「每日任務」領 🪙 {coins}。想要偷看、續命、金幣 ×2 時，仍然可以自己選擇看廣告領獎勵。'**
  String shop50(Object coins);

  /// shop_screen.dart：第一次金幣不夠時跳出的新手禮包推薦
  ///
  /// In zh, this message translates to:
  /// **'金幣不夠嗎？新手禮包每人限購一次，是最划算的方案。'**
  String get shop51;

  /// shop_screen.dart：新手禮包推薦視窗的關閉按鈕
  ///
  /// In zh, this message translates to:
  /// **'先不用'**
  String get shop52;

  /// endless_screen.dart：喝過酸梅湯後結算視窗的看廣告按鈕
  ///
  /// In zh, this message translates to:
  /// **'看廣告再來一輪，開局就是大胃王時間'**
  String get endless77;

  /// endless_screen.dart：看廣告再來一輪，開局的提示
  ///
  /// In zh, this message translates to:
  /// **'開局大胃王時間！前 {feverMatches} 組分數 ×{feverMultiplier}'**
  String endless78(Object feverMatches, Object feverMultiplier);

  /// home_screen.dart：下半部的大招牌標題，進夜市街
  ///
  /// In zh, this message translates to:
  /// **'開始遊戲'**
  String get home21;

  /// home_screen.dart：開始遊戲招牌的副標
  ///
  /// In zh, this message translates to:
  /// **'逛夜市・玩翻牌・顧攤位'**
  String get home22;

  /// home_screen.dart：開始遊戲招牌右邊的按鈕
  ///
  /// In zh, this message translates to:
  /// **'出發'**
  String get home23;

  /// settings_screen.dart：打開玩法說明
  ///
  /// In zh, this message translates to:
  /// **'玩法說明'**
  String get settings28;

  /// settings_screen.dart：玩法說明的副標
  ///
  /// In zh, this message translates to:
  /// **'翻牌、道具和各種玩法怎麼玩'**
  String get settings29;

  /// settings_screen.dart：玩法說明的區塊標題
  ///
  /// In zh, this message translates to:
  /// **'遊戲'**
  String get settings30;

  /// street_screen.dart：標題
  ///
  /// In zh, this message translates to:
  /// **'夜市街'**
  String get street01;

  /// street_screen.dart：街口牌樓
  ///
  /// In zh, this message translates to:
  /// **'夜市入口'**
  String get street02;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'我的攤位'**
  String get street03;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'記憶翻牌攤'**
  String get street04;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'撈金魚'**
  String get street05;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'射氣球'**
  String get street06;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'套圈圈'**
  String get street07;

  /// street_screen.dart：攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'彈珠台'**
  String get street08;

  /// street_screen.dart：還沒開放的攤位鐵門上的牌子
  ///
  /// In zh, this message translates to:
  /// **'即將開張'**
  String get street09;

  /// street_screen.dart：玩家小人頭上的牌子
  ///
  /// In zh, this message translates to:
  /// **'你'**
  String get street11;

  /// street_screen.dart：翻牌攤視窗的說明
  ///
  /// In zh, this message translates to:
  /// **'翻開兩張一樣的小吃就能吃掉，三種玩法任你挑：'**
  String get street12;

  /// street_screen.dart：翻牌攤：夜市大胃王按鈕
  ///
  /// In zh, this message translates to:
  /// **'大胃王'**
  String get street13;

  /// street_screen.dart：翻牌攤：每日挑戰按鈕
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰'**
  String get street14;

  /// street_screen.dart：翻牌攤：夜市走透透按鈕
  ///
  /// In zh, this message translates to:
  /// **'走透透'**
  String get street15;

  /// street_screen.dart：翻牌攤：大胃王還沒有最高分
  ///
  /// In zh, this message translates to:
  /// **'還沒挑戰過'**
  String get street17;

  /// street_screen.dart：我的攤位視窗的說明
  ///
  /// In zh, this message translates to:
  /// **'客人會自己上門，記得回來領收入、升級攤車。'**
  String get street19;

  /// street_screen.dart：左箭頭的螢幕報讀
  ///
  /// In zh, this message translates to:
  /// **'往左走'**
  String get street21;

  /// street_screen.dart：右箭頭的螢幕報讀
  ///
  /// In zh, this message translates to:
  /// **'往右走'**
  String get street22;

  /// street_screen.dart：還沒開放的攤位說明
  ///
  /// In zh, this message translates to:
  /// **'這攤還沒開張，之後會陸續開放更多夜市小遊戲。'**
  String get street23;

  /// street_screen.dart：小地圖：我的攤位
  ///
  /// In zh, this message translates to:
  /// **'攤位'**
  String get street24;

  /// street_screen.dart：小地圖：翻牌攤
  ///
  /// In zh, this message translates to:
  /// **'翻牌'**
  String get street25;

  /// street_screen.dart：小地圖：撈金魚
  ///
  /// In zh, this message translates to:
  /// **'金魚'**
  String get street26;

  /// street_screen.dart：小地圖：射氣球
  ///
  /// In zh, this message translates to:
  /// **'氣球'**
  String get street27;

  /// street_screen.dart：小地圖：套圈圈
  ///
  /// In zh, this message translates to:
  /// **'套圈'**
  String get street28;

  /// street_screen.dart：小地圖：彈珠台
  ///
  /// In zh, this message translates to:
  /// **'彈珠'**
  String get street29;

  /// street_screen.dart：夜市街我的攤位還沒開張的說明
  ///
  /// In zh, this message translates to:
  /// **'開一間自己的雞排店！開張費 🪙 {cost}，客人上門就有金幣，翻牌翻到雞排可以補食材。'**
  String street30(int cost);

  /// street_screen.dart：我的攤位按鈕（還沒有收入時）
  ///
  /// In zh, this message translates to:
  /// **'進攤位'**
  String get street31;

  /// street_screen.dart：翻牌攤：大胃王最高分
  ///
  /// In zh, this message translates to:
  /// **'最高 {score}'**
  String street16(int score);

  /// street_screen.dart：翻牌攤：走透透目前到第幾攤
  ///
  /// In zh, this message translates to:
  /// **'第 {level} 攤'**
  String street18(int level);

  /// street_screen.dart：我的攤位按鈕（有收入可以領）
  ///
  /// In zh, this message translates to:
  /// **'進攤位・可領 🪙 {coins}'**
  String street20(int coins);

  /// stall_screen.dart：人氣條標題
  ///
  /// In zh, this message translates to:
  /// **'人氣'**
  String get stall02;

  /// stall_screen.dart：人氣高
  ///
  /// In zh, this message translates to:
  /// **'熱鬧滾滾'**
  String get stall03;

  /// stall_screen.dart：人氣中
  ///
  /// In zh, this message translates to:
  /// **'普普通通'**
  String get stall04;

  /// stall_screen.dart：人氣低
  ///
  /// In zh, this message translates to:
  /// **'冷冷清清'**
  String get stall05;

  /// stall_screen.dart：收入卡標題
  ///
  /// In zh, this message translates to:
  /// **'攤位收入'**
  String get stall06;

  /// stall_screen.dart：累積時間
  ///
  /// In zh, this message translates to:
  /// **'已營業 {hours} 小時 {minutes} 分・最多累積 {max} 小時'**
  String stall07(int hours, int minutes, int max);

  /// stall_screen.dart：每小時收入
  ///
  /// In zh, this message translates to:
  /// **'每小時約 🪙 {coins}'**
  String stall08(int coins);

  /// stall_screen.dart：看廣告領雙倍按鈕
  ///
  /// In zh, this message translates to:
  /// **'看廣告領 2 倍'**
  String get stall09;

  /// stall_screen.dart：領收入按鈕
  ///
  /// In zh, this message translates to:
  /// **'領取'**
  String get stall10;

  /// stall_screen.dart：領收入後的提示
  ///
  /// In zh, this message translates to:
  /// **'領到 🪙 {coins}！'**
  String stall11(int coins);

  /// stall_screen.dart：廣告播不了
  ///
  /// In zh, this message translates to:
  /// **'廣告還沒準備好，等一下再試試'**
  String get stall12;

  /// stall_screen.dart：攤車等級
  ///
  /// In zh, this message translates to:
  /// **'攤車 Lv.{level}'**
  String stall13(int level);

  /// stall_screen.dart：攤車效果
  ///
  /// In zh, this message translates to:
  /// **'每份 🪙 {price}・食材最多 {stock} 份'**
  String stall14(int price, int stock);

  /// stall_screen.dart：升級按鈕
  ///
  /// In zh, this message translates to:
  /// **'🪙 {cost} 升級'**
  String stall15(int cost);

  /// stall_screen.dart：升級按鈕：滿級
  ///
  /// In zh, this message translates to:
  /// **'已滿級'**
  String get stall16;

  /// stall_screen.dart：招牌菜數量
  ///
  /// In zh, this message translates to:
  /// **'雞排口味 {count}/{max}'**
  String stall17(int count, int max);

  /// stall_screen.dart：招牌菜說明
  ///
  /// In zh, this message translates to:
  /// **'口味越多，人氣值上限越高'**
  String get stall18;

  /// stall_screen.dart：上架按鈕
  ///
  /// In zh, this message translates to:
  /// **'🪙 {cost} 上架'**
  String stall19(int cost);

  /// stall_screen.dart：上架按鈕：滿了
  ///
  /// In zh, this message translates to:
  /// **'已滿'**
  String get stall20;

  /// stall_screen.dart：食材剩多少
  ///
  /// In zh, this message translates to:
  /// **'食材 {stock}/{max}'**
  String stall21(int stock, int max);

  /// stall_screen.dart：食材那一列
  ///
  /// In zh, this message translates to:
  /// **'翻牌翻到一對雞排補 {match} 份'**
  String stall22(Object match);

  /// stall_screen.dart：補貨按鈕
  ///
  /// In zh, this message translates to:
  /// **'去翻牌補貨'**
  String get stall23;

  /// stall_screen.dart：金幣不夠
  ///
  /// In zh, this message translates to:
  /// **'金幣不夠，去翻牌賺金幣吧！'**
  String get stall24;

  /// stall_screen.dart：上架視窗標題
  ///
  /// In zh, this message translates to:
  /// **'選一種新口味上架'**
  String get stall25;

  /// stall_screen.dart：沒有候選小吃
  ///
  /// In zh, this message translates to:
  /// **'所有口味都上架了！'**
  String get stall26;

  /// stall_screen.dart：上架成功
  ///
  /// In zh, this message translates to:
  /// **'{name}上架了！'**
  String stall27(Object name);

  /// stall_screen.dart：升級成功
  ///
  /// In zh, this message translates to:
  /// **'升到 Lv.{level}！每份賣 🪙 {price}'**
  String stall28(int level, int price);

  /// stall_screen.dart：售完時路人的對話泡泡
  ///
  /// In zh, this message translates to:
  /// **'沒東西吃…'**
  String get stall30;

  /// stall_screen.dart：冷清時路人的對話泡泡
  ///
  /// In zh, this message translates to:
  /// **'好冷清喔…'**
  String get stall31;

  /// stall_screen.dart：食材賣完的牌子
  ///
  /// In zh, this message translates to:
  /// **'今日售完'**
  String get stall32;

  /// stall_screen.dart：沒有收入時的說明
  ///
  /// In zh, this message translates to:
  /// **'還沒有收入，客人正在路上'**
  String get stall33;

  /// stall_screen.dart：改名按鈕和視窗標題
  ///
  /// In zh, this message translates to:
  /// **'幫攤位取名字'**
  String get stall34;

  /// stall_screen.dart：改名視窗：取消
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get stall36;

  /// stall_screen.dart：改名視窗：確定
  ///
  /// In zh, this message translates to:
  /// **'好'**
  String get stall37;

  /// No description provided for @stallTabManage.
  ///
  /// In zh, this message translates to:
  /// **'經營'**
  String get stallTabManage;

  /// No description provided for @stallTabRival.
  ///
  /// In zh, this message translates to:
  /// **'擂台'**
  String get stallTabRival;

  /// No description provided for @stallTabDecor.
  ///
  /// In zh, this message translates to:
  /// **'裝潢'**
  String get stallTabDecor;

  /// 雞排口味，id 是 cutlet_flavor.dart 的 CutletFlavor.name
  ///
  /// In zh, this message translates to:
  /// **'{id, select, original{原味} saltPepper{椒鹽} spicy{香辣} plum{梅子} cheese{起司} other{}}'**
  String flavorName(String id);

  /// 口味加上雞排，例如「香辣雞排」
  ///
  /// In zh, this message translates to:
  /// **'{flavor}雞排'**
  String flavorDish(Object flavor);

  /// cooking_screen.dart：選粉罐
  ///
  /// In zh, this message translates to:
  /// **'客人要「{food}」，拿哪一罐？'**
  String cookPickCan(Object food);

  /// cooking_screen.dart：拿錯粉罐
  ///
  /// In zh, this message translates to:
  /// **'拿錯了！客人要的是{flavor}'**
  String cookWrongCan(Object flavor);

  /// 翻牌配對到雞排，接在配對訊息後面
  ///
  /// In zh, this message translates to:
  /// **'{head}・雞排食材 +{count}'**
  String stallRestocked(Object head, Object count);

  /// 客人點幾份
  ///
  /// In zh, this message translates to:
  /// **'{count, select, 1{一份} 2{兩份} 3{三份} 4{四份} 5{五份} 6{六份} 7{七份} 8{八份} 9{九份} 10{十份} other{{count} 份}}'**
  String portions(String count);

  /// stall_screen.dart：這一批客人都招呼完了
  ///
  /// In zh, this message translates to:
  /// **'下一位客人 {time} 後上門'**
  String stallNextCustomer(Object time);

  /// cooking_screen.dart：一次點好幾份時的進度
  ///
  /// In zh, this message translates to:
  /// **'第 {portion}/{count} 份・第 {step}/2 步'**
  String cookPortion(Object portion, Object count, Object step);

  /// cooking_screen.dart：好幾份的結算
  ///
  /// In zh, this message translates to:
  /// **'完美 {perfect} 份・不錯 {good} 份・失手 {poor} 份'**
  String cookGrades(Object perfect, Object good, Object poor);

  /// stall_screen.dart：做到一半離開的訂單
  ///
  /// In zh, this message translates to:
  /// **'已炸好 {done}/{count} 份'**
  String cookDone(Object done, Object count);

  /// 客人點不同口味，list 是「香辣兩份、起司一份」
  ///
  /// In zh, this message translates to:
  /// **'我要{list}！'**
  String orderMixed(Object list);

  /// stall_screen.dart：裝潢列的標題
  ///
  /// In zh, this message translates to:
  /// **'裝潢攤位'**
  String get stall39;

  /// stall_screen.dart：裝潢列的說明
  ///
  /// In zh, this message translates to:
  /// **'換招牌、燈串和擺飾，還能提高人氣上限'**
  String get stall40;

  /// stall_screen.dart：裝潢列的按鈕
  ///
  /// In zh, this message translates to:
  /// **'去裝潢'**
  String get stall41;

  /// stall_screen.dart：裝潢分頁
  ///
  /// In zh, this message translates to:
  /// **'招牌'**
  String get stall42;

  /// stall_screen.dart：裝潢分頁
  ///
  /// In zh, this message translates to:
  /// **'燈串'**
  String get stall43;

  /// stall_screen.dart：裝潢分頁
  ///
  /// In zh, this message translates to:
  /// **'擺飾'**
  String get stall44;

  /// stall_screen.dart：購買裝潢的按鈕
  ///
  /// In zh, this message translates to:
  /// **'🪙 {cost} 購買'**
  String stall45(int cost);

  /// stall_screen.dart：換上已經買的裝潢
  ///
  /// In zh, this message translates to:
  /// **'使用'**
  String get stall46;

  /// stall_screen.dart：正在用的裝潢
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get stall47;

  /// stall_screen.dart：把裝潢收起來，恢復原樣
  ///
  /// In zh, this message translates to:
  /// **'收起來'**
  String get stall48;

  /// stall_screen.dart：裝潢名稱：招牌
  ///
  /// In zh, this message translates to:
  /// **'手刻木匾'**
  String get stall49;

  /// stall_screen.dart：裝潢名稱：招牌
  ///
  /// In zh, this message translates to:
  /// **'復古燈箱'**
  String get stall50;

  /// stall_screen.dart：裝潢名稱：招牌
  ///
  /// In zh, this message translates to:
  /// **'霓虹招牌'**
  String get stall51;

  /// stall_screen.dart：裝潢名稱：燈串
  ///
  /// In zh, this message translates to:
  /// **'彩旗燈泡'**
  String get stall52;

  /// stall_screen.dart：裝潢名稱：燈串
  ///
  /// In zh, this message translates to:
  /// **'燈籠串'**
  String get stall53;

  /// stall_screen.dart：裝潢名稱：燈串
  ///
  /// In zh, this message translates to:
  /// **'星月燈串'**
  String get stall54;

  /// stall_screen.dart：裝潢名稱：擺飾
  ///
  /// In zh, this message translates to:
  /// **'金桔盆栽'**
  String get stall55;

  /// stall_screen.dart：裝潢名稱：擺飾
  ///
  /// In zh, this message translates to:
  /// **'招財貓'**
  String get stall56;

  /// stall_screen.dart：裝潢名稱：擺飾
  ///
  /// In zh, this message translates to:
  /// **'扭蛋機'**
  String get stall57;

  /// stall_screen.dart：攤車換外觀的慶祝橫幅
  ///
  /// In zh, this message translates to:
  /// **'升級成{name}！'**
  String stall58(Object name);

  /// 攤位外觀名稱（Lv.4）
  ///
  /// In zh, this message translates to:
  /// **'大攤車'**
  String get stall59;

  /// 攤位外觀名稱（Lv.7）
  ///
  /// In zh, this message translates to:
  /// **'小店面'**
  String get stall60;

  /// 攤位外觀名稱（Lv.10）
  ///
  /// In zh, this message translates to:
  /// **'排隊名店'**
  String get stall61;

  /// 攤位外觀名稱（Lv.13）
  ///
  /// In zh, this message translates to:
  /// **'老字號店舖'**
  String get stallLookOldShop;

  /// 攤位外觀名稱（Lv.16）
  ///
  /// In zh, this message translates to:
  /// **'金瓦樓閣'**
  String get stallLookGoldTower;

  /// 攤位外觀名稱（Lv.19）
  ///
  /// In zh, this message translates to:
  /// **'紅磚街屋'**
  String get stallLookBrickHouse;

  /// 攤位外觀名稱（Lv.22）
  ///
  /// In zh, this message translates to:
  /// **'巴洛克洋樓'**
  String get stallLookBaroque;

  /// 攤位外觀名稱（Lv.25）
  ///
  /// In zh, this message translates to:
  /// **'霓虹雞排樓'**
  String get stallLookNeon;

  /// 攤位外觀名稱（Lv.28）
  ///
  /// In zh, this message translates to:
  /// **'金頂寶塔'**
  String get stallLookPagoda;

  /// 攤位外觀名稱（Lv.30）
  ///
  /// In zh, this message translates to:
  /// **'雞排總部'**
  String get stallLookHeadquarters;

  /// street_screen.dart：路人走過我的攤位（還沒開張）
  ///
  /// In zh, this message translates to:
  /// **'這攤還沒開耶。'**
  String get street32;

  /// street_screen.dart：路人走過我的攤位（冷清或賣完）
  ///
  /// In zh, this message translates to:
  /// **'嗯…沒什麼新鮮的。'**
  String get street33;

  /// street_screen.dart：路人走過我的攤位（普通）
  ///
  /// In zh, this message translates to:
  /// **'看起來不錯，下次來吃！'**
  String get street34;

  /// street_screen.dart：路人走過我的攤位（生意好）
  ///
  /// In zh, this message translates to:
  /// **'哇，好香！排隊排隊！'**
  String get street35;

  /// street_screen.dart：路人停在記憶翻牌攤
  ///
  /// In zh, this message translates to:
  /// **'來玩翻牌囉！'**
  String get street36;

  /// street_screen.dart：路人停在記憶翻牌攤（另一位）
  ///
  /// In zh, this message translates to:
  /// **'我也來翻一下！'**
  String get street37;

  /// street_screen.dart：路人停在記憶翻牌攤（輪流）
  ///
  /// In zh, this message translates to:
  /// **'今天一定要破紀錄！'**
  String get street38;

  /// street_screen.dart：路人停在記憶翻牌攤（輪流）
  ///
  /// In zh, this message translates to:
  /// **'翻牌最好玩了！'**
  String get street39;

  /// street_screen.dart：路人停在記憶翻牌攤，另一位（輪流）
  ///
  /// In zh, this message translates to:
  /// **'記憶力大考驗！'**
  String get street40;

  /// street_screen.dart：路人停在記憶翻牌攤，另一位（輪流）
  ///
  /// In zh, this message translates to:
  /// **'看我一次翻對！'**
  String get street41;

  /// street_screen.dart：路人停在還沒開張的攤位（輪流）
  ///
  /// In zh, this message translates to:
  /// **'這攤什麼時候開啊？'**
  String get street42;

  /// street_screen.dart：路人停在還沒開張的攤位（輪流）
  ///
  /// In zh, this message translates to:
  /// **'好期待喔！'**
  String get street43;

  /// street_screen.dart：路人停在還沒開張的攤位（輪流）
  ///
  /// In zh, this message translates to:
  /// **'下次再來看看。'**
  String get street44;

  /// street_screen.dart：路人走過我的攤位，還沒開張（輪流）
  ///
  /// In zh, this message translates to:
  /// **'咦？這攤還沒營業。'**
  String get street45;

  /// street_screen.dart：路人走過我的攤位，冷清或賣完（輪流）
  ///
  /// In zh, this message translates to:
  /// **'好冷清喔，去別攤看看。'**
  String get street46;

  /// street_screen.dart：路人走過我的攤位，冷清或賣完（輪流）
  ///
  /// In zh, this message translates to:
  /// **'今天好像沒什麼東西。'**
  String get street47;

  /// street_screen.dart：路人在我的攤位櫃台前，生意好（輪流）
  ///
  /// In zh, this message translates to:
  /// **'老闆，來一份！'**
  String get street48;

  /// street_screen.dart：路人在我的攤位櫃台前，生意好（輪流）
  ///
  /// In zh, this message translates to:
  /// **'這攤好熱門！'**
  String get street49;

  /// street_screen.dart：路人走過我的攤位，普通（輪流）
  ///
  /// In zh, this message translates to:
  /// **'聞起來還不錯耶。'**
  String get street50;

  /// street_screen.dart：路人走過我的攤位，普通（輪流）
  ///
  /// In zh, this message translates to:
  /// **'等等再來買！'**
  String get street51;

  /// street_screen.dart：夜市街我的攤位人氣標記（還沒開張）
  ///
  /// In zh, this message translates to:
  /// **'尚未開張'**
  String get street52;

  /// street_screen.dart：夜市街我的攤位人氣標記（食材賣完）
  ///
  /// In zh, this message translates to:
  /// **'賣完了'**
  String get street53;

  /// street_screen.dart：人氣標記給讀螢幕軟體的說明
  ///
  /// In zh, this message translates to:
  /// **'人氣：{level}'**
  String street54(String level);

  /// street_screen.dart：夜市街我的攤位人氣標記的小字
  ///
  /// In zh, this message translates to:
  /// **'熱門'**
  String get street55;

  /// street_screen.dart：夜市街我的攤位人氣標記的小字
  ///
  /// In zh, this message translates to:
  /// **'普通'**
  String get street56;

  /// street_screen.dart：夜市街我的攤位人氣標記的小字
  ///
  /// In zh, this message translates to:
  /// **'冷清'**
  String get street57;

  /// tutorial：首頁新手導覽，指著開始遊戲
  ///
  /// In zh, this message translates to:
  /// **'來逛夜市吧！'**
  String get tutorial01;

  /// tutorial：夜市街新手導覽，指著走透透
  ///
  /// In zh, this message translates to:
  /// **'先從「大胃王」開始！'**
  String get tutorial02;

  /// tutorial：選擇夜市新手導覽，指著第一攤
  ///
  /// In zh, this message translates to:
  /// **'點第一攤開始玩'**
  String get tutorial03;

  /// tutorial：第一關新手導覽，指著牌
  ///
  /// In zh, this message translates to:
  /// **'翻開兩張一樣的小吃就能吃掉！'**
  String get tutorial04;

  /// tutorial：新手導覽的跳過按鈕
  ///
  /// In zh, this message translates to:
  /// **'跳過教學'**
  String get tutorial05;

  /// street_screen.dart：我的攤位人氣牌，存夠開張費時
  ///
  /// In zh, this message translates to:
  /// **'可以開張了！'**
  String get street58;

  /// street_screen.dart：我的攤位開張按鈕
  ///
  /// In zh, this message translates to:
  /// **'🪙 {cost} 開張'**
  String street59(int cost);

  /// street_screen.dart：金幣不夠開張時的按鈕（按了走去翻牌攤）
  ///
  /// In zh, this message translates to:
  /// **'存到 🪙 {cost} 就能開張（{coins}/{cost}）'**
  String street60(int cost, int coins);

  /// street_screen.dart：付了開張費後的提示
  ///
  /// In zh, this message translates to:
  /// **'開張囉！客人很快就會上門'**
  String get street61;

  /// level_select_screen.dart：存夠開張費時的橫幅
  ///
  /// In zh, this message translates to:
  /// **'存到 🪙 {cost} 了！回夜市街開一間自己的攤位吧'**
  String levelSelect04(int cost);

  /// No description provided for @street62.
  ///
  /// In zh, this message translates to:
  /// **'開張大吉！'**
  String get street62;

  /// street_screen.dart：進場開場白第 1 句，主角剛走進夜市
  ///
  /// In zh, this message translates to:
  /// **'哇，夜市好熱鬧！'**
  String get street63;

  /// street_screen.dart：進場開場白第 2 句，站在準備中的攤位前
  ///
  /// In zh, this message translates to:
  /// **'這就是我的攤位，\n今天開始準備開店！'**
  String get street64;

  /// street_screen.dart：進場開場白第 3 句，金幣還不夠
  ///
  /// In zh, this message translates to:
  /// **'開張要 🪙 {cost}，\n先去翻牌賺金幣吧！'**
  String street65(int cost);

  /// street_screen.dart：進場開場白第 3 句，金幣已經夠開張
  ///
  /// In zh, this message translates to:
  /// **'金幣存夠了，來開張吧！'**
  String get street66;

  /// street_screen.dart：跳過進場開場白
  ///
  /// In zh, this message translates to:
  /// **'跳過'**
  String get street67;

  /// goldfish：開始前的說明第 1 行
  ///
  /// In zh, this message translates to:
  /// **'按住水面，放下紙網'**
  String get fish01;

  /// goldfish：開始前的說明第 2 行
  ///
  /// In zh, this message translates to:
  /// **'慢慢靠近，等魚游進網子再放開'**
  String get fish02;

  /// goldfish：開始前的說明第 3 行
  ///
  /// In zh, this message translates to:
  /// **'紙泡久了會破，動太快魚會嚇跑'**
  String get fish03;

  /// goldfish：紙網剩多少的標籤
  ///
  /// In zh, this message translates to:
  /// **'紙網'**
  String get fish04;

  /// goldfish：一次撈到兩隻以上
  ///
  /// In zh, this message translates to:
  /// **'一次 {count} 隻！ +{coins}'**
  String fish05(int count, int coins);

  /// goldfish：撈到一隻
  ///
  /// In zh, this message translates to:
  /// **'{name} +{coins}'**
  String fish06(Object name, int coins);

  /// goldfish：紙網破了
  ///
  /// In zh, this message translates to:
  /// **'破了！還有 {left} 支'**
  String fish07(int left);

  /// goldfish：最後一支破了
  ///
  /// In zh, this message translates to:
  /// **'紙網都破了'**
  String get fish08;

  /// goldfish：結算標題
  ///
  /// In zh, this message translates to:
  /// **'收網囉！'**
  String get fish09;

  /// goldfish：一隻都沒撈到的結算標題
  ///
  /// In zh, this message translates to:
  /// **'魚兒都溜走了'**
  String get fish10;

  /// goldfish：結算：每種幾隻
  ///
  /// In zh, this message translates to:
  /// **'{name} ×{count}'**
  String fish11(Object name, int count);

  /// goldfish：結算總數
  ///
  /// In zh, this message translates to:
  /// **'{count} 隻，🪙 {coins}'**
  String fish12(int count, int coins);

  /// goldfish：一隻都沒撈到的建議
  ///
  /// In zh, this message translates to:
  /// **'紙網輕輕放，等魚自己游過來'**
  String get fish13;

  /// goldfish：破紀錄
  ///
  /// In zh, this message translates to:
  /// **'新紀錄！'**
  String get fish14;

  /// goldfish：個人紀錄
  ///
  /// In zh, this message translates to:
  /// **'個人紀錄：{best} 隻'**
  String fish15(int best);

  /// goldfish：結算：不看廣告
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，再撈一次'**
  String fish16(int coins);

  /// goldfish：沒撈到時的按鈕
  ///
  /// In zh, this message translates to:
  /// **'再撈一次'**
  String get fish17;

  /// goldfish：離開
  ///
  /// In zh, this message translates to:
  /// **'回到夜市街'**
  String get fish18;

  /// goldfish：金魚名稱
  ///
  /// In zh, this message translates to:
  /// **'紅金魚'**
  String get fish19;

  /// goldfish：金魚名稱
  ///
  /// In zh, this message translates to:
  /// **'花金魚'**
  String get fish20;

  /// goldfish：金魚名稱
  ///
  /// In zh, this message translates to:
  /// **'黑金魚'**
  String get fish21;

  /// goldfish：金魚名稱（稀有）
  ///
  /// In zh, this message translates to:
  /// **'黃金魚'**
  String get fish22;

  /// goldfish：夜市街撈金魚攤的說明
  ///
  /// In zh, this message translates to:
  /// **'拿紙網撈金魚換金幣！一次三支，破了就收攤'**
  String get fish23;

  /// goldfish：夜市街的開始按鈕
  ///
  /// In zh, this message translates to:
  /// **'開始撈金魚'**
  String get fish24;

  /// goldfish：夜市街的個人紀錄
  ///
  /// In zh, this message translates to:
  /// **'個人紀錄：一局 {best} 隻'**
  String fish25(int best);

  /// goldfish：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'按住水面放下紙網，拖到金魚旁邊，放開就撈起來。'**
  String get howToFish1;

  /// goldfish：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'一局 {nets} 支紙網、最多 {seconds} 秒，第一次放下紙網才開始計時。'**
  String howToFish2(int nets, int seconds);

  /// goldfish：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'紙泡在水裡會變薄，移動越多薄得越快；魚越重越容易破。'**
  String get howToFish3;

  /// goldfish：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'紅金魚 {red}、花金魚 {calico}、黑金魚 {black}、稀有的黃金魚 {gold} 枚金幣；一次撈多隻有加碼。撈金魚攤升級後會出現更多種魚，越稀有越值錢。'**
  String howToFish4(int red, int calico, int black, int gold);

  /// card_modes_screen.dart：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'桌子塞滿前，吃越多越好'**
  String get modes01;

  /// card_modes_screen.dart：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'一天一次，每天規則都不一樣'**
  String get modes02;

  /// card_modes_screen.dart：玩法說明
  ///
  /// In zh, this message translates to:
  /// **'一攤一攤闖關，收集星星'**
  String get modes03;

  /// No description provided for @stall62.
  ///
  /// In zh, this message translates to:
  /// **'收入王排行榜'**
  String get stall62;

  /// No description provided for @shop53.
  ///
  /// In zh, this message translates to:
  /// **'夜市攤位'**
  String get shop53;

  /// No description provided for @shop54.
  ///
  /// In zh, this message translates to:
  /// **'道具・裝備・卡背'**
  String get shop54;

  /// No description provided for @item26.
  ///
  /// In zh, this message translates to:
  /// **'備用紙網'**
  String get item26;

  /// No description provided for @item27.
  ///
  /// In zh, this message translates to:
  /// **'這一局多 1 支紙網'**
  String get item27;

  /// No description provided for @item28.
  ///
  /// In zh, this message translates to:
  /// **'厚紙網'**
  String get item28;

  /// No description provided for @item29.
  ///
  /// In zh, this message translates to:
  /// **'這一局紙網比較耐泡、不容易破'**
  String get item29;

  /// No description provided for @fish26.
  ///
  /// In zh, this message translates to:
  /// **'用道具（這局不列入排行榜）'**
  String get fish26;

  /// No description provided for @fish27.
  ///
  /// In zh, this message translates to:
  /// **'看廣告領'**
  String get fish27;

  /// No description provided for @fish28.
  ///
  /// In zh, this message translates to:
  /// **'多一支紙網！'**
  String get fish28;

  /// No description provided for @fish29.
  ///
  /// In zh, this message translates to:
  /// **'換上厚紙網！'**
  String get fish29;

  /// No description provided for @fish30.
  ///
  /// In zh, this message translates to:
  /// **'這局用了道具，不列入排行榜'**
  String get fish30;

  /// No description provided for @shop55.
  ///
  /// In zh, this message translates to:
  /// **'撈金魚攤'**
  String get shop55;

  /// No description provided for @shop56.
  ///
  /// In zh, this message translates to:
  /// **'魚飼料・補網膠帶・大網框・網框造型'**
  String get shop56;

  /// No description provided for @rank01.
  ///
  /// In zh, this message translates to:
  /// **'成就 {done}/{total}'**
  String rank01(int done, int total);

  /// No description provided for @rank02.
  ///
  /// In zh, this message translates to:
  /// **'夜市大胃王最高分'**
  String get rank02;

  /// No description provided for @rank03.
  ///
  /// In zh, this message translates to:
  /// **'每日挑戰（今天）'**
  String get rank03;

  /// No description provided for @rank04.
  ///
  /// In zh, this message translates to:
  /// **'撈金魚最高分'**
  String get rank04;

  /// 成就頁排行榜列表的名稱
  ///
  /// In zh, this message translates to:
  /// **'射氣球最高分'**
  String get rankBalloons;

  /// 成就頁排行榜列表的名稱
  ///
  /// In zh, this message translates to:
  /// **'套圈圈最高分'**
  String get rankRings;

  /// 成就頁排行榜列表的名稱
  ///
  /// In zh, this message translates to:
  /// **'彈珠台最高分'**
  String get rankPinball;

  /// No description provided for @rank05.
  ///
  /// In zh, this message translates to:
  /// **'攤位收入王'**
  String get rank05;

  /// No description provided for @rank06.
  ///
  /// In zh, this message translates to:
  /// **'我的最佳：{value}'**
  String rank06(int value);

  /// No description provided for @rank07.
  ///
  /// In zh, this message translates to:
  /// **'我的累計：🪙 {value}'**
  String rank07(int value);

  /// No description provided for @rank08.
  ///
  /// In zh, this message translates to:
  /// **'還沒有紀錄'**
  String get rank08;

  /// No description provided for @rank09.
  ///
  /// In zh, this message translates to:
  /// **'點一下看全世界排名（Game Center）'**
  String get rank09;

  /// No description provided for @rank10.
  ///
  /// In zh, this message translates to:
  /// **'看全部排行榜'**
  String get rank10;

  /// No description provided for @tutorial06.
  ///
  /// In zh, this message translates to:
  /// **'過關拿星星，每攤最多 3 顆，看你能集滿幾顆！'**
  String get tutorial06;

  /// No description provided for @tutorial07.
  ///
  /// In zh, this message translates to:
  /// **'金幣可以買道具、裝潢攤位，按＋可以買金幣'**
  String get tutorial07;

  /// No description provided for @tutorial08.
  ///
  /// In zh, this message translates to:
  /// **'商店買道具和卡背，每日任務領金幣，排行榜跟全世界比高分'**
  String get tutorial08;

  /// No description provided for @tutorial09.
  ///
  /// In zh, this message translates to:
  /// **'商店買道具和卡背，每日任務領金幣，達成成就拿獎勵'**
  String get tutorial09;

  /// No description provided for @tutorial10.
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集小吃、金魚和金幣收藏，忘了怎麼玩就看玩法說明'**
  String get tutorial10;

  /// No description provided for @tutorial11.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get tutorial11;

  /// No description provided for @tutorial12.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get tutorial12;

  /// No description provided for @street68.
  ///
  /// In zh, this message translates to:
  /// **'金幣攤'**
  String get street68;

  /// No description provided for @street69.
  ///
  /// In zh, this message translates to:
  /// **'金幣'**
  String get street69;

  /// No description provided for @street70.
  ///
  /// In zh, this message translates to:
  /// **'快來金幣攤補充，馬上回去逛夜市吧！\n買道具、強化裝備、裝潢攤位、換新卡背\n每日簽到、轉盤、看廣告也能領，即將推出更多新品！'**
  String get street70;

  /// No description provided for @rival01.
  ///
  /// In zh, this message translates to:
  /// **'本週擂台'**
  String get rival01;

  /// No description provided for @rival02.
  ///
  /// In zh, this message translates to:
  /// **'雞排阿伯'**
  String get rival02;

  /// No description provided for @rival03.
  ///
  /// In zh, this message translates to:
  /// **'冰店阿嬤'**
  String get rival03;

  /// No description provided for @rival04.
  ///
  /// In zh, this message translates to:
  /// **'魷魚哥'**
  String get rival04;

  /// No description provided for @rival05.
  ///
  /// In zh, this message translates to:
  /// **'珍奶妹'**
  String get rival05;

  /// No description provided for @rival06.
  ///
  /// In zh, this message translates to:
  /// **'「少年仔，這禮拜看誰賣得多！」'**
  String get rival06;

  /// No description provided for @rival07.
  ///
  /// In zh, this message translates to:
  /// **'「阿嬤做四十年了，你慢慢學。」'**
  String get rival07;

  /// No description provided for @rival08.
  ///
  /// In zh, this message translates to:
  /// **'「我的炭火可是很旺的喔！」'**
  String get rival08;

  /// No description provided for @rival09.
  ///
  /// In zh, this message translates to:
  /// **'「我的客人都在排隊，你呢？」'**
  String get rival09;

  /// No description provided for @rival10.
  ///
  /// In zh, this message translates to:
  /// **'還剩 {days} 天 {hours} 小時'**
  String rival10(int days, int hours);

  /// No description provided for @rival11.
  ///
  /// In zh, this message translates to:
  /// **'剩不到 1 小時'**
  String get rival11;

  /// No description provided for @rival12.
  ///
  /// In zh, this message translates to:
  /// **'你'**
  String get rival12;

  /// No description provided for @rival13.
  ///
  /// In zh, this message translates to:
  /// **'再賣 {portions} 份雞排就能拿{medal}（🪙 {coins}）'**
  String rival13(int portions, String medal, int coins);

  /// No description provided for @rival14.
  ///
  /// In zh, this message translates to:
  /// **'大勝！下週一來領 🪙 {coins}'**
  String rival14(int coins);

  /// No description provided for @rival15.
  ///
  /// In zh, this message translates to:
  /// **'🥉 雖敗猶榮'**
  String get rival15;

  /// No description provided for @rival28.
  ///
  /// In zh, this message translates to:
  /// **'差 🪙 {coins} 就追上{name}了！'**
  String rival28(int coins, String name);

  /// No description provided for @rival16.
  ///
  /// In zh, this message translates to:
  /// **'🥈 小贏'**
  String get rival16;

  /// No description provided for @rival17.
  ///
  /// In zh, this message translates to:
  /// **'🥇 大勝'**
  String get rival17;

  /// No description provided for @rival18.
  ///
  /// In zh, this message translates to:
  /// **'上週擂台結果'**
  String get rival18;

  /// No description provided for @rival19.
  ///
  /// In zh, this message translates to:
  /// **'這次沒達標，下週再拚！'**
  String get rival19;

  /// No description provided for @rival20.
  ///
  /// In zh, this message translates to:
  /// **'領取 🪙 {coins}'**
  String rival20(int coins);

  /// No description provided for @rival21.
  ///
  /// In zh, this message translates to:
  /// **'好，下週再來'**
  String get rival21;

  /// No description provided for @rival22.
  ///
  /// In zh, this message translates to:
  /// **'👑 夜市新霸主'**
  String get rival22;

  /// No description provided for @rival23.
  ///
  /// In zh, this message translates to:
  /// **'領攤位收入就會算進擂台（做菜小費、看廣告多拿的不算）'**
  String get rival23;

  /// No description provided for @rival24.
  ///
  /// In zh, this message translates to:
  /// **'⚔️ 擂台中'**
  String get rival24;

  /// No description provided for @rival25.
  ///
  /// In zh, this message translates to:
  /// **'👑 領先'**
  String get rival25;

  /// No description provided for @rival26.
  ///
  /// In zh, this message translates to:
  /// **'領到擂台獎勵 🪙 {coins}！'**
  String rival26(int coins);

  /// No description provided for @rival27.
  ///
  /// In zh, this message translates to:
  /// **'大勝，本週稱號「夜市新霸主」'**
  String get rival27;

  /// No description provided for @event01.
  ///
  /// In zh, this message translates to:
  /// **'警察來了！'**
  String get event01;

  /// No description provided for @event02.
  ///
  /// In zh, this message translates to:
  /// **'快把 {count} 樣東西收進推車！'**
  String event02(int count);

  /// No description provided for @event03.
  ///
  /// In zh, this message translates to:
  /// **'躲過了！'**
  String get event03;

  /// No description provided for @event04.
  ///
  /// In zh, this message translates to:
  /// **'反應真快，警察沒抓到你！'**
  String get event04;

  /// No description provided for @eventPoliceRun.
  ///
  /// In zh, this message translates to:
  /// **'快溜！'**
  String get eventPoliceRun;

  /// No description provided for @eventPoliceReward.
  ///
  /// In zh, this message translates to:
  /// **'機靈獎'**
  String get eventPoliceReward;

  /// No description provided for @eventPoliceTaken.
  ///
  /// In zh, this message translates to:
  /// **'被沒收'**
  String get eventPoliceTaken;

  /// No description provided for @event05.
  ///
  /// In zh, this message translates to:
  /// **'被抓到了…'**
  String get event05;

  /// No description provided for @event06.
  ///
  /// In zh, this message translates to:
  /// **'暫停營業 {minutes} 分鐘，先休息一下吧'**
  String event06(int minutes);

  /// No description provided for @event07.
  ///
  /// In zh, this message translates to:
  /// **'好'**
  String get event07;

  /// No description provided for @event08.
  ///
  /// In zh, this message translates to:
  /// **'網紅來打卡！'**
  String get event08;

  /// No description provided for @event09.
  ///
  /// In zh, this message translates to:
  /// **'網紅幫你拍照上傳了，好多人想來吃！'**
  String get event09;

  /// No description provided for @event10.
  ///
  /// In zh, this message translates to:
  /// **'觀光團來了！'**
  String get event10;

  /// No description provided for @event11.
  ///
  /// In zh, this message translates to:
  /// **'收入放進攤位了，記得去領！'**
  String get event11;

  /// No description provided for @event12.
  ///
  /// In zh, this message translates to:
  /// **'可惜食材賣完了…快去翻牌補貨！'**
  String get event12;

  /// No description provided for @event13.
  ///
  /// In zh, this message translates to:
  /// **'暫停營業・還剩 {minutes} 分'**
  String event13(int minutes);

  /// No description provided for @event14.
  ///
  /// In zh, this message translates to:
  /// **'📸 網紅加持中，客人加倍・還剩 {minutes} 分'**
  String event14(int minutes);

  /// No description provided for @event15.
  ///
  /// In zh, this message translates to:
  /// **'暫停營業'**
  String get event15;

  /// No description provided for @event16.
  ///
  /// In zh, this message translates to:
  /// **'老闆被警察趕走了，晚點再來'**
  String get event16;

  /// No description provided for @event17.
  ///
  /// In zh, this message translates to:
  /// **'嗶嗶！這裡不能擺攤！'**
  String get event17;

  /// No description provided for @event18.
  ///
  /// In zh, this message translates to:
  /// **'咦？人呢？'**
  String get event18;

  /// No description provided for @event19.
  ///
  /// In zh, this message translates to:
  /// **'哇！警察來了！'**
  String get event19;

  /// No description provided for @event20.
  ///
  /// In zh, this message translates to:
  /// **'沒收！{minutes} 分鐘後再來擺！'**
  String event20(int minutes);

  /// No description provided for @eventReopenAd.
  ///
  /// In zh, this message translates to:
  /// **'▶ 看廣告，馬上復業'**
  String get eventReopenAd;

  /// No description provided for @eventReopenDone.
  ///
  /// In zh, this message translates to:
  /// **'復業了！客人又上門囉'**
  String get eventReopenDone;

  /// No description provided for @event21.
  ///
  /// In zh, this message translates to:
  /// **'嘿嘿，跑得快！'**
  String get event21;

  /// No description provided for @event22.
  ///
  /// In zh, this message translates to:
  /// **'嗚嗚…我的錢…'**
  String get event22;

  /// No description provided for @event23.
  ///
  /// In zh, this message translates to:
  /// **'哇～好像很好吃！'**
  String get event23;

  /// No description provided for @event24.
  ///
  /// In zh, this message translates to:
  /// **'等等就上傳，拜拜～'**
  String get event24;

  /// No description provided for @event25.
  ///
  /// In zh, this message translates to:
  /// **'是網紅耶！'**
  String get event25;

  /// No description provided for @street71.
  ///
  /// In zh, this message translates to:
  /// **'買到了！'**
  String get street71;

  /// No description provided for @event26.
  ///
  /// In zh, this message translates to:
  /// **'網紅推薦的就是這攤！'**
  String get event26;

  /// No description provided for @event27.
  ///
  /// In zh, this message translates to:
  /// **'先拍照打卡📸'**
  String get event27;

  /// No description provided for @event28.
  ///
  /// In zh, this message translates to:
  /// **'排隊也值得！'**
  String get event28;

  /// No description provided for @event29.
  ///
  /// In zh, this message translates to:
  /// **'夜市現場直擊！'**
  String get event29;

  /// No description provided for @street72.
  ///
  /// In zh, this message translates to:
  /// **'好香喔～'**
  String get street72;

  /// No description provided for @seatLine1.
  ///
  /// In zh, this message translates to:
  /// **'外酥內嫩！'**
  String get seatLine1;

  /// No description provided for @seatLine2.
  ///
  /// In zh, this message translates to:
  /// **'呼～好燙好燙！'**
  String get seatLine2;

  /// No description provided for @seatLine3.
  ///
  /// In zh, this message translates to:
  /// **'這家真的好吃～'**
  String get seatLine3;

  /// No description provided for @streetSeeSit.
  ///
  /// In zh, this message translates to:
  /// **'好香喔，坐下來吃吧！'**
  String get streetSeeSit;

  /// No description provided for @streetSeeQueue.
  ///
  /// In zh, this message translates to:
  /// **'咦，好香！去排隊～'**
  String get streetSeeQueue;

  /// No description provided for @street74.
  ///
  /// In zh, this message translates to:
  /// **'趁熱吃～'**
  String get street74;

  /// No description provided for @street75.
  ///
  /// In zh, this message translates to:
  /// **'下次還要來！'**
  String get street75;

  /// No description provided for @event30.
  ///
  /// In zh, this message translates to:
  /// **'各位團員，這攤超有名喔！'**
  String get event30;

  /// No description provided for @event31.
  ///
  /// In zh, this message translates to:
  /// **'哇，好多人！'**
  String get event31;

  /// No description provided for @event32.
  ///
  /// In zh, this message translates to:
  /// **'我要一份！'**
  String get event32;

  /// No description provided for @event33.
  ///
  /// In zh, this message translates to:
  /// **'好香喔～'**
  String get event33;

  /// No description provided for @event34.
  ///
  /// In zh, this message translates to:
  /// **'拍照拍照📸'**
  String get event34;

  /// No description provided for @event35.
  ///
  /// In zh, this message translates to:
  /// **'老闆，十份！'**
  String get event35;

  /// No description provided for @event36.
  ///
  /// In zh, this message translates to:
  /// **'賣完了？下次再來吧！'**
  String get event36;

  /// No description provided for @event37.
  ///
  /// In zh, this message translates to:
  /// **'下一站，出發！'**
  String get event37;

  /// No description provided for @event38.
  ///
  /// In zh, this message translates to:
  /// **'觀光團想買 {want} 份，庫存只剩 {portions} 份…快去翻牌補貨！'**
  String event38(int want, int portions);

  /// No description provided for @eventStarPerk.
  ///
  /// In zh, this message translates to:
  /// **'客人加倍'**
  String get eventStarPerk;

  /// No description provided for @eventStarHours.
  ///
  /// In zh, this message translates to:
  /// **'{hours} 小時'**
  String eventStarHours(int hours);

  /// No description provided for @eventTourSold.
  ///
  /// In zh, this message translates to:
  /// **'賣出 {portions} 份'**
  String eventTourSold(int portions);

  /// No description provided for @event39.
  ///
  /// In zh, this message translates to:
  /// **'只剩 {portions} 份了…'**
  String event39(int portions);

  /// No description provided for @event40.
  ///
  /// In zh, this message translates to:
  /// **'那就全部包了！'**
  String get event40;

  /// No description provided for @event41.
  ///
  /// In zh, this message translates to:
  /// **'不好意思，賣完了…'**
  String get event41;

  /// No description provided for @street76.
  ///
  /// In zh, this message translates to:
  /// **'撈到一隻了！'**
  String get street76;

  /// No description provided for @street77.
  ///
  /// In zh, this message translates to:
  /// **'紙網又破了啦～'**
  String get street77;

  /// No description provided for @street78.
  ///
  /// In zh, this message translates to:
  /// **'這隻好大！'**
  String get street78;

  /// No description provided for @street79.
  ///
  /// In zh, this message translates to:
  /// **'金魚好可愛～'**
  String get street79;

  /// No description provided for @street80.
  ///
  /// In zh, this message translates to:
  /// **'再撈一次！'**
  String get street80;

  /// No description provided for @street81.
  ///
  /// In zh, this message translates to:
  /// **'換點金幣來玩！'**
  String get street81;

  /// No description provided for @street82.
  ///
  /// In zh, this message translates to:
  /// **'金幣攤好閃喔～'**
  String get street82;

  /// No description provided for @street83.
  ///
  /// In zh, this message translates to:
  /// **'存錢買裝備！'**
  String get street83;

  /// No description provided for @street84.
  ///
  /// In zh, this message translates to:
  /// **'金幣越多越好！'**
  String get street84;

  /// No description provided for @street85.
  ///
  /// In zh, this message translates to:
  /// **'今天來換一包！'**
  String get street85;

  /// No description provided for @guide01.
  ///
  /// In zh, this message translates to:
  /// **'小吃'**
  String get guide01;

  /// No description provided for @guide02.
  ///
  /// In zh, this message translates to:
  /// **'金魚'**
  String get guide02;

  /// No description provided for @guide03.
  ///
  /// In zh, this message translates to:
  /// **'金幣'**
  String get guide03;

  /// No description provided for @guide06.
  ///
  /// In zh, this message translates to:
  /// **'尚未撈到'**
  String get guide06;

  /// No description provided for @guide08.
  ///
  /// In zh, this message translates to:
  /// **'水盆裡最多的就是牠，游得不快，新手最好撈。'**
  String get guide08;

  /// No description provided for @guide09.
  ///
  /// In zh, this message translates to:
  /// **'紅白黑花紋的花金魚，游得比紅金魚快一點。'**
  String get guide09;

  /// No description provided for @guide10.
  ///
  /// In zh, this message translates to:
  /// **'圓滾滾的黑金魚又大又重，撈起來紙網容易破。'**
  String get guide10;

  /// No description provided for @guide11.
  ///
  /// In zh, this message translates to:
  /// **'難得一見的黃金魚，游得超快，撈到很幸運！'**
  String get guide11;

  /// No description provided for @guide13.
  ///
  /// In zh, this message translates to:
  /// **'一枚金幣'**
  String get guide13;

  /// No description provided for @guide14.
  ///
  /// In zh, this message translates to:
  /// **'銀幣塔'**
  String get guide14;

  /// No description provided for @guide15.
  ///
  /// In zh, this message translates to:
  /// **'金幣塔'**
  String get guide15;

  /// No description provided for @guide16.
  ///
  /// In zh, this message translates to:
  /// **'錢袋'**
  String get guide16;

  /// No description provided for @guide17.
  ///
  /// In zh, this message translates to:
  /// **'金條'**
  String get guide17;

  /// No description provided for @guide18.
  ///
  /// In zh, this message translates to:
  /// **'寶箱'**
  String get guide18;

  /// No description provided for @guide19.
  ///
  /// In zh, this message translates to:
  /// **'第一枚亮晶晶的金幣，夜市生活從這裡開始！'**
  String get guide19;

  /// No description provided for @guide20.
  ///
  /// In zh, this message translates to:
  /// **'疊得高高的銀幣，零錢越存越多。'**
  String get guide20;

  /// No description provided for @guide21.
  ///
  /// In zh, this message translates to:
  /// **'金幣疊成一座塔，小心別碰倒！'**
  String get guide21;

  /// No description provided for @guide22.
  ///
  /// In zh, this message translates to:
  /// **'沉甸甸的一袋錢，綁緊一點才不會掉出來。'**
  String get guide22;

  /// No description provided for @guide23.
  ///
  /// In zh, this message translates to:
  /// **'閃閃發亮的金條，夜市大亨的象徵。'**
  String get guide23;

  /// No description provided for @guide24.
  ///
  /// In zh, this message translates to:
  /// **'滿滿金幣和寶石的寶箱，夜市傳說級收藏！'**
  String get guide24;

  /// No description provided for @guide04.
  ///
  /// In zh, this message translates to:
  /// **'金魚圖鑑 {found} / {total}'**
  String guide04(int found, int total);

  /// No description provided for @guide05.
  ///
  /// In zh, this message translates to:
  /// **'金幣收藏 {found} / {total}'**
  String guide05(int found, int total);

  /// No description provided for @guide07.
  ///
  /// In zh, this message translates to:
  /// **'撈到 {count} 隻'**
  String guide07(int count);

  /// No description provided for @guide12.
  ///
  /// In zh, this message translates to:
  /// **'撈到 {count} 隻・每隻 🪙 {coins}'**
  String guide12(int count, int coins);

  /// No description provided for @guide25.
  ///
  /// In zh, this message translates to:
  /// **'累計 🪙 {target}'**
  String guide25(String target);

  /// No description provided for @guide26.
  ///
  /// In zh, this message translates to:
  /// **'累計賺過 🪙 {earned}'**
  String guide26(String earned);

  /// No description provided for @guide27.
  ///
  /// In zh, this message translates to:
  /// **'累計賺到 🪙 {target} 解鎖'**
  String guide27(String target);

  /// stall_screen.dart：點餐卡片，count 是「兩份」
  ///
  /// In zh, this message translates to:
  /// **'客人點了{count}{food}！'**
  String cook01(Object count, Object food);

  /// stall_screen.dart：點餐卡片
  ///
  /// In zh, this message translates to:
  /// **'還剩 {time}・完美小費 🪙 {tip}'**
  String cook02(Object time, Object tip);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'炸雞排'**
  String get cook03;

  /// stall_screen.dart：客人說的話，count 是「兩份」
  ///
  /// In zh, this message translates to:
  /// **'我要{count}{food}！'**
  String cook04(Object count, Object food);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'第 {step}/2 步'**
  String cook05(int step);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'按「下鍋」開始炸，炸到金黃酥脆就按「起鍋」！'**
  String get cook06;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'下鍋'**
  String get cook07;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'起鍋！'**
  String get cook08;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'粉罐擺到雞排正上方時按「撒」，一共撒 {count} 下！'**
  String cook09(int count);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'撒！'**
  String get cook10;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'按住倒{food}，倒到紅線就放開！只能倒一次喔'**
  String cook11(String food);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'按住倒'**
  String get cook12;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'封好膜了！快點杯子搖一搖，把量表集滿！'**
  String get cook13;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'點我搖！'**
  String get cook14;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'完美！'**
  String get cook15;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'還不錯'**
  String get cook16;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'失手了…'**
  String get cook17;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'還沒熟…'**
  String get cook18;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'炸焦了！'**
  String get cook19;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'滿出來了！'**
  String get cook20;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'撒中！'**
  String get cook21;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'沒撒到…'**
  String get cook22;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'完美出餐！'**
  String get cook23;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'出餐囉！'**
  String get cook24;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'勉強出餐…'**
  String get cook25;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'客人：「太好吃了吧！下次還來！」'**
  String get cook26;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'客人：「還不錯，謝啦～」'**
  String get cook27;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'客人：「呃…算了，還是謝謝你。」'**
  String get cook28;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'小費 🪙 {tip}'**
  String cook29(int tip);

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'回攤位'**
  String get cook31;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'客人等不及先走了…'**
  String get cook33;

  /// cooking：客人點餐
  ///
  /// In zh, this message translates to:
  /// **'搖飲料'**
  String get cook35;

  /// cooking：做菜成本
  ///
  /// In zh, this message translates to:
  /// **'金幣不夠，做這道菜要 🪙 {cost}'**
  String cook37(int cost);

  /// stall_screen.dart：做菜的食材不夠
  ///
  /// In zh, this message translates to:
  /// **'食材不夠，還差 {count} 份，先去翻牌補貨！'**
  String cook38(Object count);

  /// stall_screen.dart：點餐卡片
  ///
  /// In zh, this message translates to:
  /// **'成本 🪙 {cost}＋食材 {count} 份'**
  String cook39(Object cost, Object count);

  /// cooking_screen.dart：結算
  ///
  /// In zh, this message translates to:
  /// **'成本 −🪙 {cost}（食材 {count} 份）'**
  String cook40(Object cost, Object count);

  /// cooking：做菜成本
  ///
  /// In zh, this message translates to:
  /// **'淨賺 🪙 {net}'**
  String cook41(int net);

  /// cooking：做菜成本
  ///
  /// In zh, this message translates to:
  /// **'看廣告，小費 ×2'**
  String get cook42;

  /// cooking：做菜成本
  ///
  /// In zh, this message translates to:
  /// **'收下，淨賺 🪙 {net}'**
  String cook43(int net);

  /// cooking：做菜成本
  ///
  /// In zh, this message translates to:
  /// **'出餐！淨賺 🪙 {net}'**
  String cook44(int net);

  /// cooking：客人拿到菜開心道謝
  ///
  /// In zh, this message translates to:
  /// **'謝謝老闆！好香～'**
  String get cook45;

  /// cooking：夜市街上點了菜的客人在櫃台前等
  ///
  /// In zh, this message translates to:
  /// **'等{food}中… {time}'**
  String cook46(String food, String time);

  /// 取名視窗：第一次取名的說明
  ///
  /// In zh, this message translates to:
  /// **'會寫在夜市街的招牌上。只能免費取名一次，之後要改得到商店買招牌重置券'**
  String get rename01;

  /// 取名視窗：用卡改名的說明
  ///
  /// In zh, this message translates to:
  /// **'改好會用掉 1 張招牌重置券（持有 {count} 張）'**
  String rename02(int count);

  /// 沒有招牌重置券時的視窗標題
  ///
  /// In zh, this message translates to:
  /// **'需要招牌重置券'**
  String get rename03;

  /// 沒有招牌重置券時的說明
  ///
  /// In zh, this message translates to:
  /// **'招牌已經寫好囉！想換新店名，到夜市商店買這張券就可以。'**
  String get rename04;

  /// 沒有招牌重置券時：去商店按鈕
  ///
  /// In zh, this message translates to:
  /// **'去商店'**
  String get rename05;

  /// 商店：商品名稱
  ///
  /// In zh, this message translates to:
  /// **'招牌重置券'**
  String get rename06;

  /// 商店：商品說明（用金幣買的版本）
  ///
  /// In zh, this message translates to:
  /// **'幫攤位換一個新名字，改一次用掉一張'**
  String get rename07;

  /// 商店：買到招牌重置券
  ///
  /// In zh, this message translates to:
  /// **'購買成功！點攤位名稱旁的鉛筆就能改名'**
  String get rename08;

  /// 商店：商品說明（用真錢買的版本）
  ///
  /// In zh, this message translates to:
  /// **'幫攤位換一個新名字，改一次用掉一張。存在這支手機裡，刪除 App 後不會保留'**
  String get rename09;

  /// 取名確認視窗標題，下面的招牌會寫上新名字
  ///
  /// In zh, this message translates to:
  /// **'招牌就這樣寫囉？'**
  String get rename10;

  /// 取名確認視窗說明
  ///
  /// In zh, this message translates to:
  /// **'定下來之後，想再改名要用招牌重置券。'**
  String get rename11;

  /// 取名確認視窗：回去改
  ///
  /// In zh, this message translates to:
  /// **'再想想'**
  String get rename12;

  /// 取名確認視窗：確定
  ///
  /// In zh, this message translates to:
  /// **'就叫這個'**
  String get rename13;

  /// No description provided for @ticket01.
  ///
  /// In zh, this message translates to:
  /// **'遊戲券用完了'**
  String get ticket01;

  /// No description provided for @ticket02.
  ///
  /// In zh, this message translates to:
  /// **'先不要'**
  String get ticket02;

  /// No description provided for @ticket03.
  ///
  /// In zh, this message translates to:
  /// **'買一張 🪙 {coins}'**
  String ticket03(int coins);

  /// No description provided for @ticket04.
  ///
  /// In zh, this message translates to:
  /// **'遊戲券'**
  String get ticket04;

  /// No description provided for @ticket05.
  ///
  /// In zh, this message translates to:
  /// **'大胃王、撈金魚一局用一張\n每天送 {free} 張，明天再來領\n持有 🪙 {coins}'**
  String ticket05(int free, int coins);

  /// No description provided for @ticket06.
  ///
  /// In zh, this message translates to:
  /// **'金幣不夠，可以看廣告換一張'**
  String get ticket06;

  /// No description provided for @ticket07.
  ///
  /// In zh, this message translates to:
  /// **'看廣告換一張（今天還有 {count} 次）'**
  String ticket07(int count);

  /// No description provided for @ticket08.
  ///
  /// In zh, this message translates to:
  /// **'今天的廣告換券用完了'**
  String get ticket08;

  /// No description provided for @ticket09.
  ///
  /// In zh, this message translates to:
  /// **'遊戲券 ×{count}'**
  String ticket09(int count);

  /// No description provided for @stallBusy.
  ///
  /// In zh, this message translates to:
  /// **'生意熱鬧'**
  String get stallBusy;

  /// No description provided for @stallPopularityPerk.
  ///
  /// In zh, this message translates to:
  /// **'{mood}：客人一批 {group} 位，一張最多點 {count} 份'**
  String stallPopularityPerk(String mood, String group, int count);

  /// stall_screen.dart：人氣條下面，食材賣光時
  ///
  /// In zh, this message translates to:
  /// **'食材賣光了！翻牌翻到雞排就能補貨'**
  String get stallSoldOutHint;

  /// No description provided for @stallSoldOutNext.
  ///
  /// In zh, this message translates to:
  /// **'補貨後客人就會上門'**
  String get stallSoldOutNext;

  /// No description provided for @stallSoldOutIncome.
  ///
  /// In zh, this message translates to:
  /// **'食材賣光了，補貨後才有收入'**
  String get stallSoldOutIncome;

  /// No description provided for @stallSoldOutLine1.
  ///
  /// In zh, this message translates to:
  /// **'好想吃雞排…'**
  String get stallSoldOutLine1;

  /// No description provided for @stallSoldOutLine2.
  ///
  /// In zh, this message translates to:
  /// **'什麼時候補貨？'**
  String get stallSoldOutLine2;

  /// No description provided for @stallPopularityHint.
  ///
  /// In zh, this message translates to:
  /// **'做點單人氣會上升，太久沒顧攤會慢慢下降（最低 {floor}%）'**
  String stallPopularityHint(int floor);

  /// No description provided for @cookPopularity.
  ///
  /// In zh, this message translates to:
  /// **'人氣 +{points}'**
  String cookPopularity(int points);

  /// No description provided for @cookStreak.
  ///
  /// In zh, this message translates to:
  /// **'生意興隆！連續 {count} 張完美，小費 +{percent}%'**
  String cookStreak(int count, int percent);

  /// card_skins.dart：卡背裝備時的加成，perk 是 SkinPerk.name
  ///
  /// In zh, this message translates to:
  /// **'{perk, select, tour{走透透} endless{大胃王} daily{每日挑戰} goldfish{撈金魚} stall{攤位收入} stallOrder{點餐小費} pinball{彈珠台攤} claw{夾娃娃攤} other{所有金幣}} +{percent}%'**
  String skinPerk(String perk, int percent);

  /// 結算視窗：卡背加成多拿的金幣
  ///
  /// In zh, this message translates to:
  /// **'🎴 卡背加成 +🪙 {coins}'**
  String skinBonusLine(int coins);

  /// shop_screen.dart：卡背分頁上方
  ///
  /// In zh, this message translates to:
  /// **'收藏加成：擁有 {owned} 款卡背，玩出來的金幣 +{percent}%'**
  String skinCollection(int owned, int percent);

  /// No description provided for @skinIntroTitle.
  ///
  /// In zh, this message translates to:
  /// **'新功能：卡背加成！'**
  String get skinIntroTitle;

  /// home_screen.dart：更新後跳一次的公告
  ///
  /// In zh, this message translates to:
  /// **'裝備卡背，玩出來的金幣就有加成；收集越多款卡背，全部金幣再多加（最多 +{cap}%）。'**
  String skinIntroBody(int cap);

  /// No description provided for @skinIntroGo.
  ///
  /// In zh, this message translates to:
  /// **'去看卡背'**
  String get skinIntroGo;

  /// No description provided for @skinIntroLater.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get skinIntroLater;

  /// 走透透過關結算：還沒有卡背加成、金幣買得起時的提示，點了去卡背商店
  ///
  /// In zh, this message translates to:
  /// **'🎴 金幣夠買卡背了！裝備卡背能多拿金幣'**
  String get skinTip;

  /// shop_screen.dart：跟之後的遊戲攤綁在一起、還買不到的卡背
  ///
  /// In zh, this message translates to:
  /// **'🔒 即將開張'**
  String get skinUpcoming;

  /// No description provided for @skinUpcomingToast.
  ///
  /// In zh, this message translates to:
  /// **'{name}攤還在準備中，開張後玩這攤達成條件就能解鎖這款卡背'**
  String skinUpcomingToast(String name);

  /// No description provided for @skinStallLocked.
  ///
  /// In zh, this message translates to:
  /// **'🔒 攤車 Lv.{level}'**
  String skinStallLocked(int level);

  /// No description provided for @skinStallLockedToast.
  ///
  /// In zh, this message translates to:
  /// **'攤車升到 Lv.{level} 就能買{name}卡背'**
  String skinStallLockedToast(int level, String name);

  /// shop_screen.dart：記憶翻牌攤入口和卡背分頁旁的小標籤
  ///
  /// In zh, this message translates to:
  /// **'加成'**
  String get skinBonusTag;

  /// No description provided for @skinCollectionHint.
  ///
  /// In zh, this message translates to:
  /// **'每多 1 款 +{per}%，最多 +{cap}%；裝備中的卡背效果另外加'**
  String skinCollectionHint(int per, int cap);

  /// No description provided for @ticket10.
  ///
  /// In zh, this message translates to:
  /// **'還沒開始玩，遊戲券退給你了'**
  String get ticket10;

  /// No description provided for @ticket11.
  ///
  /// In zh, this message translates to:
  /// **'重新開始要再用一張遊戲券。'**
  String get ticket11;

  /// No description provided for @reminder10.
  ///
  /// In zh, this message translates to:
  /// **'攤位的收入'**
  String get reminder10;

  /// No description provided for @reminder11.
  ///
  /// In zh, this message translates to:
  /// **'攤位的收入滿了！'**
  String get reminder11;

  /// No description provided for @reminder12.
  ///
  /// In zh, this message translates to:
  /// **'攤位的收入等你來領，順便看看今天有沒有客人！'**
  String get reminder12;

  /// No description provided for @reminder13.
  ///
  /// In zh, this message translates to:
  /// **'簽到獎勵和免費轉盤等你來領！'**
  String get reminder13;

  /// No description provided for @reminder15.
  ///
  /// In zh, this message translates to:
  /// **'攤位的食材賣光了，收入等你來領！'**
  String get reminder15;

  /// No description provided for @reminder14.
  ///
  /// In zh, this message translates to:
  /// **'好久不見！回來逛夜市，簽到和免費轉盤都等著你。'**
  String get reminder14;

  /// No description provided for @streetInfoLevel.
  ///
  /// In zh, this message translates to:
  /// **'攤車'**
  String get streetInfoLevel;

  /// No description provided for @streetInfoStock.
  ///
  /// In zh, this message translates to:
  /// **'食材'**
  String get streetInfoStock;

  /// No description provided for @streetInfoStockValue.
  ///
  /// In zh, this message translates to:
  /// **'{count} 份'**
  String streetInfoStockValue(int count);

  /// No description provided for @streetInfoBuyTicket.
  ///
  /// In zh, this message translates to:
  /// **'點我買券'**
  String get streetInfoBuyTicket;

  /// No description provided for @streetInfoBest.
  ///
  /// In zh, this message translates to:
  /// **'個人紀錄'**
  String get streetInfoBest;

  /// No description provided for @streetInfoFishValue.
  ///
  /// In zh, this message translates to:
  /// **'{best} 隻'**
  String streetInfoFishValue(int best);

  /// No description provided for @streetInfoNone.
  ///
  /// In zh, this message translates to:
  /// **'還沒有'**
  String get streetInfoNone;

  /// No description provided for @streetInfoWheelDone.
  ///
  /// In zh, this message translates to:
  /// **'明天再來'**
  String get streetInfoWheelDone;

  /// No description provided for @streetInfoOpen.
  ///
  /// In zh, this message translates to:
  /// **'點我看看'**
  String get streetInfoOpen;

  /// No description provided for @streetInfoDailyReady.
  ///
  /// In zh, this message translates to:
  /// **'{count} 項可以領'**
  String streetInfoDailyReady(int count);

  /// No description provided for @streetInfoDailyDone.
  ///
  /// In zh, this message translates to:
  /// **'今天都領完了'**
  String get streetInfoDailyDone;

  /// No description provided for @streetInfoAdCoins.
  ///
  /// In zh, this message translates to:
  /// **'看廣告領 {coins}'**
  String streetInfoAdCoins(int coins);

  /// No description provided for @streetInfoAdCoinsLeft.
  ///
  /// In zh, this message translates to:
  /// **'今天還有 {count} 次'**
  String streetInfoAdCoinsLeft(int count);

  /// No description provided for @streetInfoAdCoinsTap.
  ///
  /// In zh, this message translates to:
  /// **'點我看廣告'**
  String get streetInfoAdCoinsTap;

  /// No description provided for @decorSetOldTown.
  ///
  /// In zh, this message translates to:
  /// **'古早味老攤'**
  String get decorSetOldTown;

  /// No description provided for @decorSetFortune.
  ///
  /// In zh, this message translates to:
  /// **'招財開運'**
  String get decorSetFortune;

  /// No description provided for @decorSetNeon.
  ///
  /// In zh, this message translates to:
  /// **'霓虹夜店'**
  String get decorSetNeon;

  /// No description provided for @stallOverflow.
  ///
  /// In zh, this message translates to:
  /// **'人氣爆滿'**
  String get stallOverflow;

  /// No description provided for @decorCardBonus.
  ///
  /// In zh, this message translates to:
  /// **'人氣上限 +{bonus}%'**
  String decorCardBonus(int bonus);

  /// No description provided for @decorCardBonusHidden.
  ///
  /// In zh, this message translates to:
  /// **'人氣上限 +？'**
  String get decorCardBonusHidden;

  /// No description provided for @decorBonusNow.
  ///
  /// In zh, this message translates to:
  /// **'人氣上限 {cap}%（裝潢 +{bonus}%）'**
  String decorBonusNow(int cap, int bonus);

  /// No description provided for @decorSetsHint.
  ///
  /// In zh, this message translates to:
  /// **'隱藏搭配 {found}/{total}：同一套擺在一起，人氣上限再加！'**
  String decorSetsHint(int found, int total);

  /// No description provided for @decorSetUnknown.
  ///
  /// In zh, this message translates to:
  /// **'？？？'**
  String get decorSetUnknown;

  /// No description provided for @decorSetLocked.
  ///
  /// In zh, this message translates to:
  /// **'尚未發現'**
  String get decorSetLocked;

  /// No description provided for @decorSetFoundTitle.
  ///
  /// In zh, this message translates to:
  /// **'發現隱藏搭配！'**
  String get decorSetFoundTitle;

  /// No description provided for @decorSetFoundBody.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」擺出兩件，人氣上限 +{bonus}%\n三件湊齊還有更多加成！'**
  String decorSetFoundBody(String name, int bonus);

  /// No description provided for @decorSetDoneTitle.
  ///
  /// In zh, this message translates to:
  /// **'搭配湊齊！'**
  String get decorSetDoneTitle;

  /// No description provided for @decorSetDoneBody.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」三件湊齊，人氣上限一共 +{bonus}%'**
  String decorSetDoneBody(String name, int bonus);

  /// No description provided for @popOverflowTitle.
  ///
  /// In zh, this message translates to:
  /// **'人氣突破 100%！'**
  String get popOverflowTitle;

  /// No description provided for @popOverflowBody.
  ///
  /// In zh, this message translates to:
  /// **'攤位爆滿，客人比以前更多！\n口味、攤車和裝潢讓人氣上限到了 {cap}%'**
  String popOverflowBody(int cap);

  /// No description provided for @popOverflowOk.
  ///
  /// In zh, this message translates to:
  /// **'太棒了！'**
  String get popOverflowOk;

  /// No description provided for @unlockEvents.
  ///
  /// In zh, this message translates to:
  /// **'突發事件'**
  String get unlockEvents;

  /// No description provided for @unlockTitle.
  ///
  /// In zh, this message translates to:
  /// **'解鎖新功能：{name}！'**
  String unlockTitle(String name);

  /// No description provided for @unlockGo.
  ///
  /// In zh, this message translates to:
  /// **'去看看'**
  String get unlockGo;

  /// No description provided for @unlockEventsBody.
  ///
  /// In zh, this message translates to:
  /// **'攤車變大，開始有名氣了！\n之後進攤位可能遇到網紅打卡、觀光團上門，也可能遇到警察來取締，要快點收攤！'**
  String get unlockEventsBody;

  /// No description provided for @unlockDecorBody.
  ///
  /// In zh, this message translates to:
  /// **'有了店面就來布置吧！\n招牌、燈串、擺飾都能換，買過的裝潢還會提高人氣上限。'**
  String get unlockDecorBody;

  /// No description provided for @unlockRivalBody.
  ///
  /// In zh, this message translates to:
  /// **'成了夜市名店，來挑戰別家攤位！\n每週和對手比賣出份數，達標就有獎勵。'**
  String get unlockRivalBody;

  /// No description provided for @unlockTapTab.
  ///
  /// In zh, this message translates to:
  /// **'點這裡看看{name}'**
  String unlockTapTab(String name);

  /// No description provided for @unlockDecorGuide.
  ///
  /// In zh, this message translates to:
  /// **'買過的裝潢會加人氣上限；同一套擺在一起，還有隱藏的搭配加成！'**
  String get unlockDecorGuide;

  /// No description provided for @unlockRivalGuide.
  ///
  /// In zh, this message translates to:
  /// **'這週的對手在這裡：做生意賣出的份數會算進擂台，達到銅、銀、金就有獎勵。'**
  String get unlockRivalGuide;

  /// No description provided for @unlockLocked.
  ///
  /// In zh, this message translates to:
  /// **'攤車 Lv.{level} 解鎖{name}'**
  String unlockLocked(int level, String name);

  /// No description provided for @unlockNext.
  ///
  /// In zh, this message translates to:
  /// **'下一個解鎖：Lv.{level} {name}'**
  String unlockNext(int level, String name);

  /// stall_screen.dart：攤位收入卡，食材快賣光時
  ///
  /// In zh, this message translates to:
  /// **'食材只剩 {count} 份，大約 {minutes} 分鐘後賣光，記得去翻牌補貨！'**
  String stallLowStock(int count, int minutes);

  /// shop_screen.dart：夜市攤位分頁裡賣攤位裝潢的那一攤
  ///
  /// In zh, this message translates to:
  /// **'攤位裝潢'**
  String get shopDecorStall;

  /// shop_screen.dart：攤位裝潢那一格的小字
  ///
  /// In zh, this message translates to:
  /// **'招牌・燈串・擺飾'**
  String get shopDecorNote;

  /// shop_screen.dart：還沒開攤位就點攤位裝潢
  ///
  /// In zh, this message translates to:
  /// **'先到夜市街開攤位，才能裝潢'**
  String get shopDecorNoStall;

  /// shop_screen.dart：買了攤位裝潢
  ///
  /// In zh, this message translates to:
  /// **'買下「{name}」，已經換上攤位了！'**
  String shopDecorBought(String name);

  /// shop_screen.dart：換上買過的攤位裝潢
  ///
  /// In zh, this message translates to:
  /// **'攤位換上「{name}」了'**
  String shopDecorUsed(String name);

  /// street_screen.dart：撈金魚攤還沒開幕的說明
  ///
  /// In zh, this message translates to:
  /// **'撈金魚攤準備中！走透透過到第 {level} 攤就開幕，還差 {left} 攤'**
  String boothFishSoon(int level, int left);

  /// street_screen.dart：撈金魚攤還沒開幕，帶去走透透的按鈕
  ///
  /// In zh, this message translates to:
  /// **'去走透透'**
  String get boothGoTour;

  /// street_screen.dart：鐵門上的開幕進度
  ///
  /// In zh, this message translates to:
  /// **'走透透 {done}/{level}'**
  String boothProgress(int done, int level);

  /// street_screen.dart：遊戲攤開幕動畫的大字
  ///
  /// In zh, this message translates to:
  /// **'遊戲攤解鎖囉！'**
  String get boothOpenBanner;

  /// street_screen.dart：開幕視窗標題
  ///
  /// In zh, this message translates to:
  /// **'撈金魚攤開幕了！'**
  String get boothOpenTitle;

  /// street_screen.dart：開幕視窗內容
  ///
  /// In zh, this message translates to:
  /// **'第一次免費撈一次，看看能撈到幾隻金魚！'**
  String get boothOpenBody;

  /// street_screen.dart：開幕後第一次免費的按鈕
  ///
  /// In zh, this message translates to:
  /// **'免費撈一次'**
  String get boothFreePlay;

  /// street_screen.dart：開幕視窗的次要按鈕
  ///
  /// In zh, this message translates to:
  /// **'等等再玩'**
  String get boothLater;

  /// game_screen.dart：過關視窗，撈金魚攤開幕倒數
  ///
  /// In zh, this message translates to:
  /// **'再過 {left} 攤，撈金魚攤就開幕！'**
  String boothTourCountdown(int left);

  /// game_screen.dart：過關視窗，剛好開幕
  ///
  /// In zh, this message translates to:
  /// **'🎉 撈金魚攤開幕了！回夜市街看看'**
  String get boothTourUnlocked;

  /// level_select_screen.dart：過這攤會開幕撈金魚攤
  ///
  /// In zh, this message translates to:
  /// **'🐟 解鎖撈金魚'**
  String get boothLevelTag;

  /// shop／排行榜：撈金魚攤還沒開幕
  ///
  /// In zh, this message translates to:
  /// **'🔒 走透透過第 {level} 攤開放'**
  String boothLocked(int level);

  /// 配到稀有小吃的提示（head 是原本的配對訊息，大胃王是空字串）
  ///
  /// In zh, this message translates to:
  /// **'✨稀有小吃！{head}'**
  String rareFoodMatched(String head);

  /// 配到季節限定小吃的提示
  ///
  /// In zh, this message translates to:
  /// **'🏮季節限定！{head}'**
  String seasonalFoodMatched(String head);

  /// 走透透結算：配到稀有／季節小吃多拿的金幣（已算進上面的金幣）
  ///
  /// In zh, this message translates to:
  /// **'✨ {food}加成 +🪙 {coins}'**
  String specialBonusLine(String food, int coins);

  /// 大胃王結算：配到過稀有／季節小吃的加成
  ///
  /// In zh, this message translates to:
  /// **'✨ 吃到稀有小吃，金幣 +{percent}%（已算進上面）'**
  String specialBonusEndless(int percent);

  /// achievements.dart：收集 30 種小吃
  ///
  /// In zh, this message translates to:
  /// **'夜市美食家'**
  String get achievementFoods30;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集 30 種小吃（含稀有和季節限定）'**
  String get achievementFoods30Desc;

  /// card_skins.dart：收集 30 種小吃的成就卡背
  ///
  /// In zh, this message translates to:
  /// **'夜市美食家'**
  String get skinGourmet;

  /// 小吃圖鑑：稀有小吃的小標籤
  ///
  /// In zh, this message translates to:
  /// **'稀有'**
  String get foodGuideRare;

  /// 小吃圖鑑：季節限定小吃的小標籤
  ///
  /// In zh, this message translates to:
  /// **'季節'**
  String get foodGuideSeasonal;

  /// 小吃圖鑑：稀有小吃介紹最後一行，effect 是 rareEffect
  ///
  /// In zh, this message translates to:
  /// **'✨ 稀有小吃：偶爾才會上桌，配到這一局金幣 +10%。\n大胃王效果：{effect}'**
  String foodGuideRareNote(String effect);

  /// 小吃圖鑑：季節限定小吃介紹最後一行，from/to 是「12/1」這種日期
  ///
  /// In zh, this message translates to:
  /// **'🏮 季節限定：{from}～{to} 才會上桌，配到這一局金幣 +10%'**
  String foodGuideSeasonNote(String from, String to);

  /// 小吃圖鑑：還沒收錄的稀有小吃
  ///
  /// In zh, this message translates to:
  /// **'稀有？'**
  String get foodGuideLockedRare;

  /// 小吃圖鑑：還沒收錄的季節限定小吃，顯示出現期間
  ///
  /// In zh, this message translates to:
  /// **'{from}～{to}'**
  String foodGuideLockedSeason(String from, String to);

  /// 小吃圖鑑上方的收集進度
  ///
  /// In zh, this message translates to:
  /// **'收集獎勵 {found}/{total}'**
  String foodMilestoneTitle(int found, int total);

  /// 領完圖鑑里程碑的提示，item 是「＋道具名」或空字串
  ///
  /// In zh, this message translates to:
  /// **'{coins} 金幣{item}已領取'**
  String foodMilestoneClaimed(int coins, String item);

  /// 稀有小吃在大胃王的效果說明（圖鑑用），id 是 Food.id
  ///
  /// In zh, this message translates to:
  /// **'{id, select, stinky_tofu{香味飄出來，亮出桌上一組對子} oyster_vermicelli{一碗下肚，桌上收掉 2 組} pepper_bun{吃完精神好，下一組分數 ×2} wheel_cake{順手多吃一組，照連擊加分} douhua{老闆停下來看你吃，接下來 5 翻不上菜} gua_bao{吃飽有力氣，下一次翻錯不斷連擊} other{}}'**
  String rareEffect(String id);

  /// 大胃王配到稀有小吃時的提示，id 是 Food.id
  ///
  /// In zh, this message translates to:
  /// **'{id, select, stinky_tofu{香味指路！看亮起來的那組} oyster_vermicelli{桌上收掉 2 組} pepper_bun{下一組分數 ×2} wheel_cake{順手多吃一組} douhua{老闆 5 翻不上菜} gua_bao{連擊護盾！下次翻錯不斷連擊} other{}}'**
  String rareEffectDone(String id);

  /// 走透透開局提示：這一攤的招牌小吃
  ///
  /// In zh, this message translates to:
  /// **'這攤招牌是{food}，第一組就配到它金幣 +{percent}%'**
  String signatureHint(String food, int percent);

  /// 走透透第一組就配到招牌小吃
  ///
  /// In zh, this message translates to:
  /// **'🏮先吃招牌！{head}'**
  String signatureMatched(String head);

  /// 走透透結算：先吃招牌多拿的金幣（已算進上面的金幣）
  ///
  /// In zh, this message translates to:
  /// **'🏮 先吃招牌{food} +🪙 {coins}'**
  String signatureBonusLine(String food, int coins);

  /// 選擇夜市列表：這一攤的招牌小吃
  ///
  /// In zh, this message translates to:
  /// **'招牌：{food}'**
  String signatureTag(String food);

  /// 小吃圖鑑：這道小吃是哪個夜市的招牌
  ///
  /// In zh, this message translates to:
  /// **'🏮 招牌小吃：{markets}'**
  String signatureGuideNote(String markets);

  /// 撈金魚 1.0.20 新增的魚名，kind 是 FishKind.name
  ///
  /// In zh, this message translates to:
  /// **'{kind, select, silver{小銀魚} guppy{大肚魚} pearl{珍珠鱗} lionhead{獅子頭} bubbleEye{水泡眼} turtle{小烏龜} koi{錦鯉寶寶} other{}}'**
  String fishKindName(String kind);

  /// 圖鑑：1.0.20 新增的魚介紹
  ///
  /// In zh, this message translates to:
  /// **'{kind, select, silver{小小一隻、游得很快，身體很輕，紙網不太會破，新手最好撈。} guppy{一群一群游進來，一隻很便宜，一網撈好幾隻才划算。} pearl{鱗片一顆一顆像珍珠，圓滾滾游很慢，但是很重，紙網要夠新。} lionhead{頭上長滿肉瘤像獅子的鬃毛，又胖又重，撈的時候要小心。} bubbleEye{眼睛下面掛著兩個大水泡，被嚇到會亂衝亂竄。} turtle{慢慢划水，不怕紙網的水花，可是殼很重，一不小心紙網就破了。} koi{夜市很少見的錦鯉寶寶，游得飛快，撈到就是今晚的大獎。} other{}}'**
  String fishKindAbout(String kind);

  /// 撈金魚畫面標題下：攤位等級和升級進度
  ///
  /// In zh, this message translates to:
  /// **'攤位 Lv.{level}・再撈 {left} 隻升級'**
  String fishStallProgress(int level, int left);

  /// 撈金魚攤已經最高級
  ///
  /// In zh, this message translates to:
  /// **'攤位 Lv.{level}（最高級）'**
  String fishStallMax(int level);

  /// 撈金魚結算：攤位升級，fish 是新出現的魚名
  ///
  /// In zh, this message translates to:
  /// **'🎉 撈金魚攤升到 Lv.{level}！開始出現{fish}'**
  String fishStallLevelUp(int level, String fish);

  /// 圖鑑：還沒撈到、攤位等級還不夠的魚
  ///
  /// In zh, this message translates to:
  /// **'攤位 Lv.{level} 出現'**
  String fishGuideLocked(int level);

  /// achievements.dart：圖鑑收集 7 種魚
  ///
  /// In zh, this message translates to:
  /// **'撈魚好手'**
  String get achievementFish7;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集 7 種魚'**
  String get achievementFish7Desc;

  /// achievements.dart：圖鑑收集全部 11 種魚
  ///
  /// In zh, this message translates to:
  /// **'撈魚達人'**
  String get achievementFishAll;

  /// achievements.dart
  ///
  /// In zh, this message translates to:
  /// **'圖鑑收集全部 11 種魚'**
  String get achievementFishAllDesc;

  /// card_skins.dart：收集全部魚的成就卡背
  ///
  /// In zh, this message translates to:
  /// **'撈魚達人'**
  String get skinFishMaster;

  /// 首頁點星星的說明視窗標題
  ///
  /// In zh, this message translates to:
  /// **'⭐ 星星 {stars} / {max}'**
  String starsInfoTitle(int stars, int max);

  /// 首頁星星說明：時間條下面的一句話
  ///
  /// In zh, this message translates to:
  /// **'時間剩越多，星星越多'**
  String get starsInfoHow;

  /// 首頁星星說明的關閉按鈕
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get starsInfoOk;

  /// 玩法說明：展開條列的詳細規則
  ///
  /// In zh, this message translates to:
  /// **'看詳細規則 ▾'**
  String get howToMore;

  /// 玩法說明：收起詳細規則
  ///
  /// In zh, this message translates to:
  /// **'收起來 ▴'**
  String get howToLess;

  /// 玩法說明圖解下面的短說明
  ///
  /// In zh, this message translates to:
  /// **'{id, select, remember{先記住位置} same{一樣就配對} different{不一樣蓋回去} time_stars{時間剩越多，星星越多} stars_coins{星越多\n金幣越多} next_stall{過關開\n下一攤} signature{先吃招牌\n金幣 +20%} table_full{桌子塞滿\n就收攤} fever{連配 5 組\n分數加倍} all_clear{全部吃光\n加分} revive{喝酸梅湯\n再吃一輪} fish_scoop{魚游進網\n再撈} fish_tear{亂動紙會破} fish_rare{越稀有\n越值錢} ad_peek{偷看全部牌} ad_time{多一點時間} ad_double{金幣加倍} daily{每日任務} wheel{轉盤} challenge{每日挑戰} achievements{成就} guide{圖鑑} other{}}'**
  String howToPic(String id);

  /// 撈金魚攤等級說明標題
  ///
  /// In zh, this message translates to:
  /// **'🐟 撈金魚攤 Lv.{level}'**
  String fishStallInfoTitle(int level);

  /// 撈金魚攤升級進度
  ///
  /// In zh, this message translates to:
  /// **'累計撈到 {total} / {next} 隻'**
  String fishStallInfoCount(int total, int next);

  /// 撈金魚攤已滿級
  ///
  /// In zh, this message translates to:
  /// **'累計撈到 {total} 隻・已經最高級'**
  String fishStallInfoMax(int total);

  /// 撈金魚攤等級說明一句話
  ///
  /// In zh, this message translates to:
  /// **'撈越多魚，攤位升級，水盆出現新的魚'**
  String get fishStallInfoHow;

  /// 升到這一級要累計撈幾隻
  ///
  /// In zh, this message translates to:
  /// **'{count} 隻'**
  String fishStallInfoNeed(int count);

  /// 賽季名稱，例如「1 月新春賽季」
  ///
  /// In zh, this message translates to:
  /// **'{month} 月{theme}賽季'**
  String seasonTitle(int month, String theme);

  /// 每一季的主題
  ///
  /// In zh, this message translates to:
  /// **'{id, select, y2026m12{暖身} y2027m01{新春} y2027m02{元宵} other{大胃王}}'**
  String seasonTheme(String id);

  /// 賽季獎勵：遊戲券
  ///
  /// In zh, this message translates to:
  /// **'遊戲券 ×{count}'**
  String seasonRewardTickets(int count);

  /// 賽季獎勵：道具
  ///
  /// In zh, this message translates to:
  /// **'放大鏡、護身符各 ×{count}'**
  String seasonRewardItems(int count);

  /// 賽季獎勵：限定裝潢
  ///
  /// In zh, this message translates to:
  /// **'限定燈串「{name}」'**
  String seasonRewardDecor(String name);

  /// 賽季獎勵：限定卡背
  ///
  /// In zh, this message translates to:
  /// **'限定卡背'**
  String get seasonRewardSkin;

  /// 賽季倒數
  ///
  /// In zh, this message translates to:
  /// **'還剩 {days} 天 {hours} 小時'**
  String seasonEndsIn(int days, int hours);

  /// 賽季倒數最後一天
  ///
  /// In zh, this message translates to:
  /// **'最後 {hours} 小時！'**
  String seasonEndsInHours(int hours);

  /// 本季大胃王最高分
  ///
  /// In zh, this message translates to:
  /// **'本季最高 {score} 分'**
  String seasonBest(int score);

  /// 賽季說明一句話
  ///
  /// In zh, this message translates to:
  /// **'大胃王一局拿到門檻分數就送獎勵，每月 1 號重新開始'**
  String get seasonHow;

  /// 門檻分數（幾萬分）
  ///
  /// In zh, this message translates to:
  /// **'{man} 萬'**
  String seasonTierScore(int man);

  /// 離下一個門檻還差多少
  ///
  /// In zh, this message translates to:
  /// **'再 {need} 分拿{reward}'**
  String seasonNext(int need, String reward);

  /// 門檻全部達到
  ///
  /// In zh, this message translates to:
  /// **'本季獎勵全部拿到了！'**
  String get seasonAllDone;

  /// 大胃王結算時剛拿到的賽季獎勵
  ///
  /// In zh, this message translates to:
  /// **'🎉 賽季獎勵：{reward}'**
  String seasonGot(String reward);

  /// 大胃王結算的賽季進度
  ///
  /// In zh, this message translates to:
  /// **'🏆 {best}・{next}'**
  String seasonResult(String best, String next);

  /// 夜市街翻牌攤看板上的賽季按鈕
  ///
  /// In zh, this message translates to:
  /// **'賽季'**
  String get seasonPill;

  /// 開季公告標題
  ///
  /// In zh, this message translates to:
  /// **'🎉 {title}開始！'**
  String seasonIntroTitle(String title);

  /// 賽季說明的按鈕
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get seasonOk;

  /// 商店、裝潢上的賽季限定標籤
  ///
  /// In zh, this message translates to:
  /// **'{month} 月賽季限定'**
  String seasonLimited(int month);

  /// 點還沒拿到的賽季限定卡背
  ///
  /// In zh, this message translates to:
  /// **'{title}：大胃王一局 {man} 萬分就能拿到'**
  String seasonSkinHow(String title, int man);

  /// 點已經結束的賽季限定卡背
  ///
  /// In zh, this message translates to:
  /// **'這款是{title}限定，已經結束了'**
  String seasonSkinOver(String title);

  /// 2027 年 1 月賽季限定燈串
  ///
  /// In zh, this message translates to:
  /// **'新春燈籠'**
  String get decorLightsNewYear;

  /// 2027 年 1 月賽季限定卡背
  ///
  /// In zh, this message translates to:
  /// **'新春開運'**
  String get skinSeason202701;

  /// 新春開運卡背中間的字
  ///
  /// In zh, this message translates to:
  /// **'福'**
  String get skinSeason202701Mark;

  /// 2027 年 2 月賽季限定卡背
  ///
  /// In zh, this message translates to:
  /// **'元宵花燈'**
  String get skinSeason202702;

  /// 元宵花燈卡背中間的字
  ///
  /// In zh, this message translates to:
  /// **'圓'**
  String get skinSeason202702Mark;

  /// 2027 年 2 月賽季限定燈串
  ///
  /// In zh, this message translates to:
  /// **'元宵花燈'**
  String get decorLightsLanternFestival;

  /// 自己的名次
  ///
  /// In zh, this message translates to:
  /// **'你是第 {rank} 名・共 {total} 人'**
  String seasonBoardRank(int rank, int total);

  /// 還沒有分數
  ///
  /// In zh, this message translates to:
  /// **'還沒上榜，玩一局大胃王就上榜'**
  String get seasonBoardNotYet;

  /// 榜單標題
  ///
  /// In zh, this message translates to:
  /// **'本季排行'**
  String get seasonBoardList;

  /// 沒網路
  ///
  /// In zh, this message translates to:
  /// **'連不上排行榜，等一下再試'**
  String get seasonBoardOffline;

  /// 沒網路時的按鈕
  ///
  /// In zh, this message translates to:
  /// **'再試一次'**
  String get seasonBoardRetry;

  /// 排行榜頁底部按鈕
  ///
  /// In zh, this message translates to:
  /// **'去吃大胃王衝名次'**
  String get seasonBoardPlay;

  /// 打開 Game Center 排行榜
  ///
  /// In zh, this message translates to:
  /// **'全球歷史紀錄'**
  String get seasonBoardGlobal;

  /// 榜單下方說明
  ///
  /// In zh, this message translates to:
  /// **'長按名字可以檢舉，或不再顯示這個人的名稱'**
  String get seasonBoardHint;

  /// 長按選單
  ///
  /// In zh, this message translates to:
  /// **'檢舉這個名稱'**
  String get seasonBoardReport;

  /// 長按選單
  ///
  /// In zh, this message translates to:
  /// **'不要再顯示這個人的名稱'**
  String get seasonBoardHide;

  /// 檢舉成功
  ///
  /// In zh, this message translates to:
  /// **'已檢舉，我們會盡快處理'**
  String get seasonBoardReported;

  /// 檢舉失敗
  ///
  /// In zh, this message translates to:
  /// **'檢舉沒送出去，等一下再試'**
  String get seasonBoardReportFailed;

  /// 封鎖名稱後
  ///
  /// In zh, this message translates to:
  /// **'之後這個人只會顯示替代名稱'**
  String get seasonBoardHidden;

  /// 自己那一行的標記
  ///
  /// In zh, this message translates to:
  /// **'你'**
  String get seasonBoardYou;

  /// 榜單是空的
  ///
  /// In zh, this message translates to:
  /// **'還沒有人上榜，搶第一個！'**
  String get seasonBoardEmpty;

  /// 名次獎勵標題
  ///
  /// In zh, this message translates to:
  /// **'名次獎勵（賽季結束後發）'**
  String get seasonBoardRewards;

  /// 賽季視窗的按鈕
  ///
  /// In zh, this message translates to:
  /// **'看排行榜'**
  String get seasonBoardOpen;

  /// 設定頁開關
  ///
  /// In zh, this message translates to:
  /// **'攤位名稱可以出現在排行榜'**
  String get settingsSeasonPublic;

  /// 設定頁開關說明
  ///
  /// In zh, this message translates to:
  /// **'關掉的話，賽季排行榜上顯示替代名稱'**
  String get settingsSeasonPublicSub;

  /// 取名過濾不過
  ///
  /// In zh, this message translates to:
  /// **'這個名字不能用喔，換一個吧'**
  String get stallNameNotAllowed;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'第 1 名'**
  String get seasonRankTier1;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'第 2～3 名'**
  String get seasonRankTier2;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'前 10%'**
  String get seasonRankTier3;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'前 50%'**
  String get seasonRankTier4;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'有上榜'**
  String get seasonRankTier5;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'金獎盃・皇冠\n名字掛夜市入口\n名店 30 天\n無限暢玩 7 天\n招財貓 ×3'**
  String get seasonRankBody1;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'銀／銅獎盃\n名店 14 天\n無限暢玩 3 天\n招財貓 ×2'**
  String get seasonRankBody2;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'限定紅燈籠\n名店 7 天\n無限暢玩 1 天\n招財貓 ×1'**
  String get seasonRankBody3;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'遊戲券 ×10\n放大鏡 ×2\n護身符 ×2'**
  String get seasonRankBody4;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'遊戲券 ×5\n金幣 500'**
  String get seasonRankBody5;

  /// 排行榜名次獎勵卡片
  ///
  /// In zh, this message translates to:
  /// **'左右滑動看全部獎勵'**
  String get seasonBoardSwipe;

  /// 首頁賽季橫幅（有名次）
  ///
  /// In zh, this message translates to:
  /// **'{title}・你是第 {rank} 名'**
  String seasonBannerRank(String title, int rank);

  /// 首頁賽季橫幅（還沒名次）
  ///
  /// In zh, this message translates to:
  /// **'{title}・看排行榜'**
  String seasonBannerOpen(String title);

  /// 夜市街賽季按鈕上的名次
  ///
  /// In zh, this message translates to:
  /// **'第 {rank} 名'**
  String seasonPillRank(int rank);

  /// 大胃王結算的名次
  ///
  /// In zh, this message translates to:
  /// **'🏆 本季排行第 {rank} 名'**
  String seasonResultRank(int rank);

  /// 大胃王結算的名次（進步了）
  ///
  /// In zh, this message translates to:
  /// **'🏆 本季排行第 {rank} 名（▲{up}）'**
  String seasonResultRankUp(int rank, int up);

  /// No description provided for @streetChampion.
  ///
  /// In zh, this message translates to:
  /// **'冠軍攤位'**
  String get streetChampion;

  /// No description provided for @streetChampionShort.
  ///
  /// In zh, this message translates to:
  /// **'冠軍'**
  String get streetChampionShort;

  /// No description provided for @streetChampionVacant.
  ///
  /// In zh, this message translates to:
  /// **'虛位以待'**
  String get streetChampionVacant;

  /// No description provided for @streetChampionPlate.
  ///
  /// In zh, this message translates to:
  /// **'{month} 月冠軍'**
  String streetChampionPlate(int month);

  /// No description provided for @streetChampionEmpty.
  ///
  /// In zh, this message translates to:
  /// **'每個月大胃王賽季的第 1 名，下個月攤位會整間擺在這裡，大家的夜市街都看得到！'**
  String get streetChampionEmpty;

  /// No description provided for @streetChampionBoard.
  ///
  /// In zh, this message translates to:
  /// **'🏆 看本季排行榜，我也要上榜'**
  String get streetChampionBoard;

  /// No description provided for @streetChampionScore.
  ///
  /// In zh, this message translates to:
  /// **'冠軍成績'**
  String get streetChampionScore;

  /// No description provided for @streetChampionScoreValue.
  ///
  /// In zh, this message translates to:
  /// **'{score} 分・攤位 Lv.{level}'**
  String streetChampionScoreValue(int score, int level);

  /// No description provided for @streetChampionNote.
  ///
  /// In zh, this message translates to:
  /// **'冠軍升級、換裝潢，這裡也會跟著變。'**
  String get streetChampionNote;

  /// 夜市入口牌樓的冠軍布條
  ///
  /// In zh, this message translates to:
  /// **'{month} 月大胃王冠軍'**
  String streetGateChampion(int month);

  /// 夜市入口牌樓的冠軍布條
  ///
  /// In zh, this message translates to:
  /// **'{score} 分'**
  String streetGateScore(int score);

  /// 冠軍布條下的小木牌
  ///
  /// In zh, this message translates to:
  /// **'點布條看 {month} 月完整榜單'**
  String streetGateBoard(int month);

  /// 看已結束的賽季排行榜時，倒數牌換成這句
  ///
  /// In zh, this message translates to:
  /// **'這季已經結束'**
  String get seasonEnded;

  /// 第一季期間牌樓布條掛本季目前第一名
  ///
  /// In zh, this message translates to:
  /// **'{month} 月目前領先'**
  String streetGateLeader(int month);

  /// 目前領先布條下的小木牌
  ///
  /// In zh, this message translates to:
  /// **'點布條看本季排行榜'**
  String get streetGateBoardNow;

  /// 冠軍攤位擺本季目前第一名時的分數標題
  ///
  /// In zh, this message translates to:
  /// **'目前成績'**
  String get streetLeaderScore;

  /// 冠軍攤位擺本季目前第一名時的說明
  ///
  /// In zh, this message translates to:
  /// **'賽季還沒結束，誰拿第一名，這間攤位就換成誰的！'**
  String get streetLeaderNote;

  /// 遊戲攤名稱
  ///
  /// In zh, this message translates to:
  /// **'射氣球攤'**
  String get boothNameBalloons;

  /// 遊戲攤名稱
  ///
  /// In zh, this message translates to:
  /// **'套圈圈攤'**
  String get boothNameRings;

  /// 遊戲攤名稱
  ///
  /// In zh, this message translates to:
  /// **'彈珠台'**
  String get boothNamePinball;

  /// 遊戲攤還沒開幕（走透透條件）
  ///
  /// In zh, this message translates to:
  /// **'{name}準備中！走透透過到第 {level} 攤就開幕，還差 {left} 攤'**
  String boothSoonTour(String name, int level, int left);

  /// 遊戲攤還沒開幕（撈金魚攤等級條件）
  ///
  /// In zh, this message translates to:
  /// **'{name}準備中！撈金魚攤升到 Lv{level} 就開幕（現在 Lv{now}）'**
  String boothSoonFish(String name, int level, int now);

  /// 遊戲攤還沒開幕（我的攤位等級條件）
  ///
  /// In zh, this message translates to:
  /// **'{name}準備中！你的攤位升到 Lv{level} 就開幕（現在 Lv{now}）'**
  String boothSoonStall(String name, int level, int now);

  /// 鐵門上的開幕進度（撈金魚攤等級）
  ///
  /// In zh, this message translates to:
  /// **'撈金魚 Lv{now}/{level}'**
  String boothProgressFish(int now, int level);

  /// 鐵門上的開幕進度（我的攤位等級）
  ///
  /// In zh, this message translates to:
  /// **'攤位 Lv{now}/{level}'**
  String boothProgressStall(int now, int level);

  /// 還沒開幕，帶去撈金魚攤的按鈕
  ///
  /// In zh, this message translates to:
  /// **'去撈金魚'**
  String get boothGoFish;

  /// 還沒開幕，帶去我的攤位的按鈕
  ///
  /// In zh, this message translates to:
  /// **'去升級攤位'**
  String get boothGoStall;

  /// 開幕視窗標題
  ///
  /// In zh, this message translates to:
  /// **'{name}開幕了！'**
  String boothOpenTitleNamed(String name);

  /// 射氣球開幕視窗內容
  ///
  /// In zh, this message translates to:
  /// **'第一次免費射一次，看看能射破幾顆氣球！'**
  String get boothOpenBodyBalloons;

  /// 套圈圈開幕視窗內容
  ///
  /// In zh, this message translates to:
  /// **'第一次免費套一次，看看能套中什麼獎品！'**
  String get boothOpenBodyRings;

  /// 彈珠台開幕視窗內容
  ///
  /// In zh, this message translates to:
  /// **'第一次免費玩一次，看看彈珠會掉進哪一格！'**
  String get boothOpenBodyPinball;

  /// 開幕後第一次免費的按鈕（射氣球、套圈圈、彈珠台）
  ///
  /// In zh, this message translates to:
  /// **'免費玩一次'**
  String get boothFreePlayAny;

  /// 過關視窗，遊戲攤開幕倒數
  ///
  /// In zh, this message translates to:
  /// **'再過 {left} 攤，{name}就開幕！'**
  String boothTourCountdownNamed(int left, String name);

  /// 結算視窗：剛好達成遊戲攤開幕條件
  ///
  /// In zh, this message translates to:
  /// **'🎉 {name}開幕了！回夜市街看看'**
  String boothUnlockedNamed(String name);

  /// 走透透列表：過這攤會開幕射氣球攤
  ///
  /// In zh, this message translates to:
  /// **'🎈 解鎖射氣球'**
  String get boothLevelTagBalloons;

  /// 遊戲攤結算：個人紀錄
  ///
  /// In zh, this message translates to:
  /// **'個人紀錄：🪙 {best}'**
  String boothBestLine(int best);

  /// 夜市街資訊：遊戲攤個人紀錄
  ///
  /// In zh, this message translates to:
  /// **'🪙 {best}'**
  String boothBestValue(int best);

  /// 還沒有玩法的攤位名稱
  ///
  /// In zh, this message translates to:
  /// **'即將開張'**
  String get boothSoonName;

  /// 夜市街小地圖：還沒有玩法的攤位
  ///
  /// In zh, this message translates to:
  /// **'？？'**
  String get boothSoonShort;

  /// 射氣球操作說明（標題）
  ///
  /// In zh, this message translates to:
  /// **'點氣球射飛鏢'**
  String get balloon01;

  /// 射氣球操作說明
  ///
  /// In zh, this message translates to:
  /// **'氣球會飄，要射在前面一點，越射越快'**
  String get balloon02;

  /// 射氣球操作說明
  ///
  /// In zh, this message translates to:
  /// **'連中 3 支以上，每支多 🪙2'**
  String get balloon03;

  /// 射氣球說明圖示：金氣球
  ///
  /// In zh, this message translates to:
  /// **'+🪙{coins}\n會飛走'**
  String balloonLegendGold(int coins);

  /// 射氣球說明圖示：粉紅星星氣球
  ///
  /// In zh, this message translates to:
  /// **'多一支\n飛鏢'**
  String get balloonLegendStar;

  /// 射氣球說明圖示：冰凍氣球
  ///
  /// In zh, this message translates to:
  /// **'牆停住\n{seconds} 秒'**
  String balloonLegendFreeze(int seconds);

  /// 射氣球說明圖示：煙火氣球
  ///
  /// In zh, this message translates to:
  /// **'左右\n一起炸'**
  String get balloonLegendFirework;

  /// 射氣球說明圖示：×2 氣球
  ///
  /// In zh, this message translates to:
  /// **'{count} 支飛鏢\n🪙×2'**
  String balloonLegendDouble(int count);

  /// 射氣球說明圖示：磁鐵氣球
  ///
  /// In zh, this message translates to:
  /// **'下一支\n必中'**
  String get balloonLegendMagnet;

  /// 射氣球說明圖示：大氣球
  ///
  /// In zh, this message translates to:
  /// **'射兩下\n+🪙{coins}'**
  String balloonLegendBig(int coins);

  /// 射氣球說明圖示：迷你氣球
  ///
  /// In zh, this message translates to:
  /// **'很小顆\n+🪙{coins}'**
  String balloonLegendMini(int coins);

  /// 射氣球說明圖示：變色氣球
  ///
  /// In zh, this message translates to:
  /// **'變金色時\n+🪙{coins}'**
  String balloonLegendChameleon(int coins);

  /// 射氣球說明圖示：墨汁氣球
  ///
  /// In zh, this message translates to:
  /// **'別射！\n擋視線'**
  String get balloonLegendInk;

  /// 射氣球說明圖示：黑氣球
  ///
  /// In zh, this message translates to:
  /// **'別射！\n-🪙{coins}'**
  String balloonLegendBomb(int coins);

  /// 射破冰凍氣球
  ///
  /// In zh, this message translates to:
  /// **'冰凍！牆停 {seconds} 秒'**
  String balloonFrozen(int seconds);

  /// 射破煙火氣球
  ///
  /// In zh, this message translates to:
  /// **'煙火！'**
  String get balloonFirework;

  /// 射破 ×2 氣球
  ///
  /// In zh, this message translates to:
  /// **'接下來 {count} 支 🪙×2！'**
  String balloonDouble(int count);

  /// 射破磁鐵氣球
  ///
  /// In zh, this message translates to:
  /// **'下一支必中！'**
  String get balloonMagnet;

  /// 大氣球射裂了
  ///
  /// In zh, this message translates to:
  /// **'再一下！'**
  String get balloonCrack;

  /// 射到墨汁氣球
  ///
  /// In zh, this message translates to:
  /// **'墨汁！'**
  String get balloonInk;

  /// 射氣球：×2 還剩幾支
  ///
  /// In zh, this message translates to:
  /// **'🪙×2 剩 {count} 支'**
  String balloonDoubleLeft(int count);

  /// 攤位遊戲說明卡：第一下點擊只關掉說明
  ///
  /// In zh, this message translates to:
  /// **'👆 點一下開始'**
  String get boothTapToStart;

  /// 射氣球道具名稱
  ///
  /// In zh, this message translates to:
  /// **'加購飛鏢'**
  String get balloonItemDarts;

  /// 射氣球道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局多 {count} 支飛鏢'**
  String balloonItemDartsDesc(int count);

  /// 射氣球道具名稱
  ///
  /// In zh, this message translates to:
  /// **'準星'**
  String get balloonItemScope;

  /// 射氣球道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局命中範圍變大，飛鏢飛的時候顯示落點'**
  String get balloonItemScopeDesc;

  /// 開局用了加購飛鏢
  ///
  /// In zh, this message translates to:
  /// **'🎯 多 {count} 支飛鏢！'**
  String balloonItemDartsUsed(int count);

  /// 開局用了準星
  ///
  /// In zh, this message translates to:
  /// **'🔭 準星上膛！'**
  String get balloonItemScopeUsed;

  /// 射氣球裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'輕量飛鏢'**
  String get balloonGearLight;

  /// 射氣球裝備效果
  ///
  /// In zh, this message translates to:
  /// **'飛鏢飛快 {percent}%，比較好預判'**
  String balloonGearLightEffect(int percent);

  /// 射氣球裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'鏢袋'**
  String get balloonGearBag;

  /// 射氣球裝備效果
  ///
  /// In zh, this message translates to:
  /// **'每局多 {count} 支飛鏢'**
  String balloonGearBagEffect(int count);

  /// 飛鏢造型名稱
  ///
  /// In zh, this message translates to:
  /// **'經典紅鏢'**
  String get dartSkinClassic;

  /// 飛鏢造型名稱
  ///
  /// In zh, this message translates to:
  /// **'竹筷飛鏢'**
  String get dartSkinBamboo;

  /// 飛鏢造型名稱
  ///
  /// In zh, this message translates to:
  /// **'彩虹羽毛'**
  String get dartSkinRainbow;

  /// 飛鏢造型名稱
  ///
  /// In zh, this message translates to:
  /// **'火焰飛鏢'**
  String get dartSkinFlame;

  /// 飛鏢造型加成
  ///
  /// In zh, this message translates to:
  /// **'射氣球金幣 +{percent}%'**
  String dartSkinPerk(int percent);

  /// 預設飛鏢造型
  ///
  /// In zh, this message translates to:
  /// **'基本款，沒有加成'**
  String get dartSkinNoPerk;

  /// 射氣球攤商店分頁
  ///
  /// In zh, this message translates to:
  /// **'造型'**
  String get dartSkinTab;

  /// 射氣球結算：飛鏢造型多給的金幣
  ///
  /// In zh, this message translates to:
  /// **'🎯 飛鏢加成 +🪙 {coins}'**
  String dartSkinBonusLine(int coins);

  /// 套圈圈道具名稱
  ///
  /// In zh, this message translates to:
  /// **'加購圈圈'**
  String get ringItemExtra;

  /// 套圈圈道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局多 {count} 個圈圈'**
  String ringItemExtraDesc(int count);

  /// 套圈圈道具名稱
  ///
  /// In zh, this message translates to:
  /// **'大圈圈'**
  String get ringItemBig;

  /// 套圈圈道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局圈圈變大，比較容易套中'**
  String get ringItemBigDesc;

  /// 開局用了加購圈圈
  ///
  /// In zh, this message translates to:
  /// **'⭕ 多 {count} 個圈圈！'**
  String ringItemExtraUsed(int count);

  /// 開局用了大圈圈
  ///
  /// In zh, this message translates to:
  /// **'🛟 大圈圈上場！'**
  String get ringItemBigUsed;

  /// 套圈圈裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'穩手護腕'**
  String get ringGearSteady;

  /// 套圈圈裝備效果
  ///
  /// In zh, this message translates to:
  /// **'丟出去的亂偏少 {percent}%'**
  String ringGearSteadyEffect(int percent);

  /// 套圈圈裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'圈圈袋'**
  String get ringGearBag;

  /// 套圈圈裝備效果
  ///
  /// In zh, this message translates to:
  /// **'每局多 {count} 個圈圈'**
  String ringGearBagEffect(int count);

  /// 圈圈造型名稱
  ///
  /// In zh, this message translates to:
  /// **'彩色圈圈'**
  String get ringSkinClassic;

  /// 圈圈造型名稱
  ///
  /// In zh, this message translates to:
  /// **'竹編圈圈'**
  String get ringSkinBamboo;

  /// 圈圈造型名稱
  ///
  /// In zh, this message translates to:
  /// **'金圈圈'**
  String get ringSkinGold;

  /// 圈圈造型名稱
  ///
  /// In zh, this message translates to:
  /// **'霓虹圈圈'**
  String get ringSkinNeon;

  /// 圈圈造型加成
  ///
  /// In zh, this message translates to:
  /// **'套圈圈金幣 +{percent}%'**
  String ringSkinPerk(int percent);

  /// 套圈圈結算：圈圈造型多給的金幣
  ///
  /// In zh, this message translates to:
  /// **'⭕ 圈圈加成 +🪙 {coins}'**
  String ringSkinBonusLine(int coins);

  /// 商店：套圈圈攤
  ///
  /// In zh, this message translates to:
  /// **'套圈圈攤'**
  String get shopRingStall;

  /// 商店：套圈圈攤賣什麼
  ///
  /// In zh, this message translates to:
  /// **'加購圈圈・大圈圈・圈圈袋・圈圈造型'**
  String get shopRingNote;

  /// 彈珠台道具名稱
  ///
  /// In zh, this message translates to:
  /// **'加購彈珠'**
  String get pinItemExtra;

  /// 彈珠台道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局多 {count} 顆彈珠'**
  String pinItemExtraDesc(int count);

  /// 彈珠台道具名稱
  ///
  /// In zh, this message translates to:
  /// **'大洞口'**
  String get pinItemBig;

  /// 彈珠台道具說明
  ///
  /// In zh, this message translates to:
  /// **'這局台面上的洞變大，比較容易進'**
  String get pinItemBigDesc;

  /// 開局用了加購彈珠
  ///
  /// In zh, this message translates to:
  /// **'🔮 多 {count} 顆彈珠！'**
  String pinItemExtraUsed(int count);

  /// 開局用了大洞口
  ///
  /// In zh, this message translates to:
  /// **'🕳️ 洞口變大了！'**
  String get pinItemBigUsed;

  /// 彈珠台裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'磁鐵洞口'**
  String get pinGearMagnet;

  /// 彈珠台裝備效果
  ///
  /// In zh, this message translates to:
  /// **'台面上的洞大 {percent}%'**
  String pinGearMagnetEffect(int percent);

  /// 彈珠台裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'彈珠袋'**
  String get pinGearBag;

  /// 彈珠台裝備效果
  ///
  /// In zh, this message translates to:
  /// **'每局多 {count} 顆彈珠'**
  String pinGearBagEffect(int count);

  /// 彈珠造型名稱
  ///
  /// In zh, this message translates to:
  /// **'玻璃彈珠'**
  String get marbleSkinGlass;

  /// 彈珠造型名稱
  ///
  /// In zh, this message translates to:
  /// **'彩紋彈珠'**
  String get marbleSkinSwirl;

  /// 彈珠造型名稱
  ///
  /// In zh, this message translates to:
  /// **'金彈珠'**
  String get marbleSkinGold;

  /// 彈珠造型名稱
  ///
  /// In zh, this message translates to:
  /// **'彩虹彈珠'**
  String get marbleSkinRainbow;

  /// 彈珠造型加成
  ///
  /// In zh, this message translates to:
  /// **'彈珠台金幣 +{percent}%'**
  String marbleSkinPerk(int percent);

  /// 彈珠台結算：彈珠造型多給的金幣
  ///
  /// In zh, this message translates to:
  /// **'🔮 彈珠加成 +🪙 {coins}'**
  String marbleSkinBonusLine(int coins);

  /// 商店：彈珠台攤
  ///
  /// In zh, this message translates to:
  /// **'彈珠台攤'**
  String get shopPinballStall;

  /// 商店：彈珠台攤賣什麼
  ///
  /// In zh, this message translates to:
  /// **'加購彈珠・大洞口・彈珠袋・彈珠造型'**
  String get shopPinballNote;

  /// 商店：射氣球攤
  ///
  /// In zh, this message translates to:
  /// **'射氣球攤'**
  String get shopBalloonStall;

  /// 商店：射氣球攤賣什麼
  ///
  /// In zh, this message translates to:
  /// **'加購飛鏢・準星・鏢袋・飛鏢造型'**
  String get shopBalloonNote;

  /// 射氣球：剩下的飛鏢
  ///
  /// In zh, this message translates to:
  /// **'飛鏢'**
  String get balloonDarts;

  /// 射破氣球
  ///
  /// In zh, this message translates to:
  /// **'+🪙{coins}'**
  String balloonHit(int coins);

  /// 連續射中
  ///
  /// In zh, this message translates to:
  /// **'{count} 連中！+🪙{coins}'**
  String balloonCombo(int count, int coins);

  /// 射破星星氣球
  ///
  /// In zh, this message translates to:
  /// **'⭐ 多一支飛鏢！'**
  String get balloonExtraDart;

  /// 射到黑氣球扣金幣
  ///
  /// In zh, this message translates to:
  /// **'黑氣球！-🪙{coins}'**
  String balloonBomb(int coins);

  /// 射到黑氣球（沒金幣可扣）
  ///
  /// In zh, this message translates to:
  /// **'黑氣球！連中歸零'**
  String get balloonBombNoCoins;

  /// 射氣球：射破越多牆越快
  ///
  /// In zh, this message translates to:
  /// **'加速！'**
  String get balloonFaster;

  /// 飛鏢射空
  ///
  /// In zh, this message translates to:
  /// **'沒射中'**
  String get balloonMiss;

  /// 射氣球結算標題
  ///
  /// In zh, this message translates to:
  /// **'收工囉！'**
  String get balloonDone;

  /// 射氣球結算標題（沒射中）
  ///
  /// In zh, this message translates to:
  /// **'一顆都沒射破'**
  String get balloonNone;

  /// 射氣球結算
  ///
  /// In zh, this message translates to:
  /// **'射破 {hits} 顆，🪙 {coins}'**
  String balloonSummary(int hits, int coins);

  /// 射氣球結算（沒射中）
  ///
  /// In zh, this message translates to:
  /// **'瞄準氣球正中間，會飄的要射在前面一點'**
  String get balloonNoneTip;

  /// 射氣球結算按鈕
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，再射一次'**
  String balloonAgain(int coins);

  /// 射氣球結算按鈕（沒金幣）
  ///
  /// In zh, this message translates to:
  /// **'再射一次'**
  String get balloonAgainPlain;

  /// 夜市街按鈕
  ///
  /// In zh, this message translates to:
  /// **'開始射氣球'**
  String get balloonStart;

  /// 夜市街說明
  ///
  /// In zh, this message translates to:
  /// **'拿飛鏢射氣球換金幣！一局 10 支飛鏢、30 秒'**
  String get balloonIntro;

  /// 套圈圈操作說明（標題）
  ///
  /// In zh, this message translates to:
  /// **'往上滑，把圈圈丟出去'**
  String get ring01;

  /// 套圈圈操作說明
  ///
  /// In zh, this message translates to:
  /// **'滑越快丟越遠，往左右斜就往左右偏'**
  String get ring02;

  /// 套圈圈操作說明
  ///
  /// In zh, this message translates to:
  /// **'越後排的獎品越值錢，也越難套中'**
  String get ring03;

  /// 套圈圈：剩下的圈圈
  ///
  /// In zh, this message translates to:
  /// **'圈圈'**
  String get ringRings;

  /// 套中獎品
  ///
  /// In zh, this message translates to:
  /// **'套中了！+🪙{coins}'**
  String ringWon(int coins);

  /// 圈圈沒套中
  ///
  /// In zh, this message translates to:
  /// **'沒套中'**
  String get ringMiss;

  /// 套圈圈結算標題
  ///
  /// In zh, this message translates to:
  /// **'收攤囉！'**
  String get ringDone;

  /// 套圈圈結算標題（沒套中）
  ///
  /// In zh, this message translates to:
  /// **'一個都沒套中'**
  String get ringNone;

  /// 套圈圈結算
  ///
  /// In zh, this message translates to:
  /// **'套中 {count} 個，🪙 {coins}'**
  String ringSummary(int count, int coins);

  /// 套圈圈結算（沒套中）
  ///
  /// In zh, this message translates to:
  /// **'圈圈要落在獎品正上方才算套中'**
  String get ringNoneTip;

  /// 套圈圈結算按鈕
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，再套一次'**
  String ringAgain(int coins);

  /// 套圈圈結算按鈕（沒金幣）
  ///
  /// In zh, this message translates to:
  /// **'再套一次'**
  String get ringAgainPlain;

  /// 夜市街按鈕
  ///
  /// In zh, this message translates to:
  /// **'開始套圈圈'**
  String get ringStart;

  /// 夜市街說明
  ///
  /// In zh, this message translates to:
  /// **'丟圈圈套獎品換金幣！一局 5 個圈圈'**
  String get ringIntro;

  /// 彈珠台操作說明（標題）
  ///
  /// In zh, this message translates to:
  /// **'往下拉發射桿，放開就把彈珠射出去'**
  String get pin01;

  /// 彈珠台操作說明
  ///
  /// In zh, this message translates to:
  /// **'拉越多射越大力，不用等前一顆，可以連續發射'**
  String get pin02;

  /// 彈珠台操作說明
  ///
  /// In zh, this message translates to:
  /// **'掉進洞裡分數最高，底下越中間的格子越多分'**
  String get pin03;

  /// 彈珠台：剩下的彈珠
  ///
  /// In zh, this message translates to:
  /// **'彈珠'**
  String get pinBalls;

  /// 彈珠台發射桿提示
  ///
  /// In zh, this message translates to:
  /// **'往下拉'**
  String get pinPull;

  /// 彈珠落定得分
  ///
  /// In zh, this message translates to:
  /// **'+{points} 分'**
  String pinPoints(int points);

  /// 彈珠掉進洞
  ///
  /// In zh, this message translates to:
  /// **'進洞！+{points} 分'**
  String pinPocket(int points);

  /// 彈珠滾回發射軌道
  ///
  /// In zh, this message translates to:
  /// **'力氣不夠，彈珠還你'**
  String get pinReturned;

  /// 彈珠台結算標題
  ///
  /// In zh, this message translates to:
  /// **'打完囉！'**
  String get pinDone;

  /// 彈珠台結算
  ///
  /// In zh, this message translates to:
  /// **'總共 {points} 分，🪙 {points}'**
  String pinSummary(int points);

  /// 彈珠台結算按鈕
  ///
  /// In zh, this message translates to:
  /// **'領 🪙 {coins}，再玩一次'**
  String pinAgain(int coins);

  /// 彈珠台結算按鈕（沒金幣）
  ///
  /// In zh, this message translates to:
  /// **'再玩一次'**
  String get pinAgainPlain;

  /// 夜市街按鈕
  ///
  /// In zh, this message translates to:
  /// **'開始打彈珠'**
  String get pinStart;

  /// 夜市街說明
  ///
  /// In zh, this message translates to:
  /// **'打彈珠拿分數換金幣！一局 10 顆彈珠'**
  String get pinIntro;

  /// 彈珠台：目前分數
  ///
  /// In zh, this message translates to:
  /// **'分數'**
  String get pinScore;

  /// 路人在射氣球攤說的話
  ///
  /// In zh, this message translates to:
  /// **'啪！射破了！'**
  String get streetLineBalloons1;

  /// 路人在射氣球攤說的話
  ///
  /// In zh, this message translates to:
  /// **'金色氣球在那邊！'**
  String get streetLineBalloons2;

  /// 路人在射氣球攤說的話
  ///
  /// In zh, this message translates to:
  /// **'連射三顆！'**
  String get streetLineBalloons3;

  /// 路人在射氣球攤說的話
  ///
  /// In zh, this message translates to:
  /// **'炸彈氣球別碰！'**
  String get streetLineBalloons4;

  /// 路人在射氣球攤說的話
  ///
  /// In zh, this message translates to:
  /// **'冰凍氣球好好用'**
  String get streetLineBalloons5;

  /// 路人在彈珠台說的話
  ///
  /// In zh, this message translates to:
  /// **'30 分洞進了！'**
  String get streetLinePinball3;

  /// 路人在彈珠台說的話
  ///
  /// In zh, this message translates to:
  /// **'拉滿就往左邊跑'**
  String get streetLinePinball4;

  /// 路人在彈珠台說的話
  ///
  /// In zh, this message translates to:
  /// **'9 分格拜託拜託…'**
  String get streetLinePinball5;

  /// 路人在套圈圈攤說的話
  ///
  /// In zh, this message translates to:
  /// **'套中了！'**
  String get streetLineRings1;

  /// 路人在套圈圈攤說的話
  ///
  /// In zh, this message translates to:
  /// **'熊熊娃娃我要！'**
  String get streetLineRings2;

  /// 路人在套圈圈攤說的話
  ///
  /// In zh, this message translates to:
  /// **'再往左一點…'**
  String get streetLineRings3;

  /// 路人在套圈圈攤說的話
  ///
  /// In zh, this message translates to:
  /// **'最後一圈了！'**
  String get streetLineRings4;

  /// 路人在套圈圈攤說的話
  ///
  /// In zh, this message translates to:
  /// **'彈珠汽水套到了！'**
  String get streetLineRings5;

  /// 路人在冠軍攤位前說的話（有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'這就是冠軍的攤位！'**
  String get streetLineChampion1;

  /// 路人在冠軍攤位前說的話（有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'下一季換我上去！'**
  String get streetLineChampion2;

  /// 路人在冠軍攤位前說的話（有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'冠軍的雞排一定特別好吃'**
  String get streetLineChampion3;

  /// 路人在冠軍攤位前說的話（有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'好想跟冠軍合照～'**
  String get streetLineChampion4;

  /// 路人在冠軍攤位前說的話（有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'冠軍也是從小攤開始的吧'**
  String get streetLineChampion5;

  /// 路人在冠軍攤位前說的話（還沒有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'冠軍攤位還空著耶'**
  String get streetLineChampionNone1;

  /// 路人在冠軍攤位前說的話（還沒有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'虛位以待…誰會是冠軍？'**
  String get streetLineChampionNone2;

  /// 路人在冠軍攤位前說的話（還沒有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'這季我要拚第一！'**
  String get streetLineChampionNone3;

  /// 路人在冠軍攤位前說的話（還沒有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'大胃王排行榜衝起來！'**
  String get streetLineChampionNone4;

  /// 路人在冠軍攤位前說的話（還沒有冠軍）
  ///
  /// In zh, this message translates to:
  /// **'冠軍會擺什麼攤呢？'**
  String get streetLineChampionNone5;

  /// 路人在彈珠台說的話
  ///
  /// In zh, this message translates to:
  /// **'進洞了！'**
  String get streetLinePinball1;

  /// 路人在彈珠台說的話
  ///
  /// In zh, this message translates to:
  /// **'再一顆就好…'**
  String get streetLinePinball2;

  /// 撈金魚道具名稱
  ///
  /// In zh, this message translates to:
  /// **'魚飼料'**
  String get fishItemFeed;

  /// 撈金魚道具說明
  ///
  /// In zh, this message translates to:
  /// **'撒在第一次下網的地方，魚會游過來 6 秒，也不怕紙網'**
  String get fishItemFeedDesc;

  /// 開局用了魚飼料
  ///
  /// In zh, this message translates to:
  /// **'撒飼料囉！魚游過來了'**
  String get fishItemFeedUsed;

  /// 撈金魚道具名稱
  ///
  /// In zh, this message translates to:
  /// **'補網膠帶'**
  String get fishItemPatch;

  /// 撈金魚道具說明
  ///
  /// In zh, this message translates to:
  /// **'這一局紙網第一次要破時，自動補回一半'**
  String get fishItemPatchDesc;

  /// 開局用了補網膠帶
  ///
  /// In zh, this message translates to:
  /// **'貼好膠帶，紙網破一次也不怕'**
  String get fishItemPatchUsed;

  /// 補網膠帶把快破的紙網補起來
  ///
  /// In zh, this message translates to:
  /// **'🩹 膠帶補好了！'**
  String get fishItemPatchDone;

  /// 撈金魚開局選了道具時的提醒
  ///
  /// In zh, this message translates to:
  /// **'用了道具，這局不列入排行榜'**
  String get fishItemNoBoard;

  /// 撈金魚底部：這局沒用道具
  ///
  /// In zh, this message translates to:
  /// **'這局沒用道具'**
  String get fishItemNone;

  /// 撈金魚底部：魚飼料倒數
  ///
  /// In zh, this message translates to:
  /// **'魚飼料還剩 {seconds} 秒'**
  String fishFeedLeft(int seconds);

  /// 撈金魚底部：魚飼料效果結束
  ///
  /// In zh, this message translates to:
  /// **'魚飼料吃完了'**
  String get fishFeedDone;

  /// 撈金魚底部：膠帶還沒用掉
  ///
  /// In zh, this message translates to:
  /// **'補網膠帶待命中'**
  String get fishPatchReady;

  /// 撈金魚底部：膠帶已經用掉
  ///
  /// In zh, this message translates to:
  /// **'膠帶補過了'**
  String get fishPatchUsed;

  /// 撈金魚道具鈕下的短名稱：備用紙網
  ///
  /// In zh, this message translates to:
  /// **'備用網'**
  String get fishItemShortSpare;

  /// 夜市街遊戲攤面板標題旁的商店按鈕
  ///
  /// In zh, this message translates to:
  /// **'商店'**
  String get streetShop;

  /// 撈金魚道具名稱
  ///
  /// In zh, this message translates to:
  /// **'招財燈'**
  String get fishItemLucky;

  /// 撈金魚道具說明
  ///
  /// In zh, this message translates to:
  /// **'這一局稀有魚出現的機會加倍'**
  String get fishItemLuckyDesc;

  /// 開局用了招財燈
  ///
  /// In zh, this message translates to:
  /// **'招財燈亮了！稀有魚變多'**
  String get fishItemLuckyUsed;

  /// 撈金魚裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'輕巧網框'**
  String get fishGearCalm;

  /// 撈金魚裝備效果
  ///
  /// In zh, this message translates to:
  /// **'嚇到魚的範圍小 {percent}%'**
  String fishGearCalmEffect(int percent);

  /// 撈金魚裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'大網框'**
  String get fishGearBig;

  /// 撈金魚裝備效果
  ///
  /// In zh, this message translates to:
  /// **'紙網大 {percent}%'**
  String fishGearBigEffect(int percent);

  /// 撈金魚裝備名稱
  ///
  /// In zh, this message translates to:
  /// **'防水紙'**
  String get fishGearWaterproof;

  /// 撈金魚裝備效果
  ///
  /// In zh, this message translates to:
  /// **'紙網耗損少 {percent}%'**
  String fishGearWaterproofEffect(int percent);

  /// 網框造型名稱
  ///
  /// In zh, this message translates to:
  /// **'經典藍框'**
  String get netSkinClassic;

  /// 網框造型名稱
  ///
  /// In zh, this message translates to:
  /// **'竹編網框'**
  String get netSkinBamboo;

  /// 網框造型名稱
  ///
  /// In zh, this message translates to:
  /// **'金框'**
  String get netSkinGold;

  /// 網框造型名稱
  ///
  /// In zh, this message translates to:
  /// **'錦鯉框'**
  String get netSkinKoi;

  /// 網框造型加成
  ///
  /// In zh, this message translates to:
  /// **'撈金魚金幣 +{percent}%'**
  String netSkinPerk(int percent);

  /// 預設網框
  ///
  /// In zh, this message translates to:
  /// **'基本款，沒有加成'**
  String get netSkinNoPerk;

  /// 撈金魚攤商店分頁
  ///
  /// In zh, this message translates to:
  /// **'網框'**
  String get netSkinTab;

  /// 撈金魚結算：網框多給的金幣
  ///
  /// In zh, this message translates to:
  /// **'🥅 網框加成 +🪙 {coins}'**
  String netSkinBonusLine(int coins);

  /// 遊戲攤玩到一半按返回的確認框標題
  ///
  /// In zh, this message translates to:
  /// **'確定要返回夜市街嗎？'**
  String get boothLeaveTitle;

  /// 確認框說明：這局已經拿到金幣
  ///
  /// In zh, this message translates to:
  /// **'這局會直接結算，剩下的就不能玩了。'**
  String get boothLeaveScored;

  /// 確認框說明：這局還沒拿到金幣
  ///
  /// In zh, this message translates to:
  /// **'這局還沒拿到金幣，遊戲券不會退回。'**
  String get boothLeaveEmpty;

  /// 確認框的離開按鈕
  ///
  /// In zh, this message translates to:
  /// **'返回夜市街'**
  String get boothLeaveConfirm;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
