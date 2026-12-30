// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String foodName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'chicken_cutlet': '雞排',
        'bubble_tea': '珍珠奶茶',
        'oyster_omelette': '蚵仔煎',
        'grilled_squid': '烤魷魚',
        'xiaolongbao': '小籠包',
        'beef_noodles': '牛肉麵',
        'tanghulu': '糖葫蘆',
        'grilled_corn': '烤玉米',
        'mango_ice': '芒果冰',
        'sausage_bun': '大腸包小腸',
        'sweet_potato_balls': '地瓜球',
        'tea_egg': '茶葉蛋',
        'heilun': '黑輪',
        'fried_shrimp': '炸蝦',
        'soft_serve': '霜淇淋',
        'meat_skewer': '烤肉串',
        'egg_cake': '雞蛋糕',
        'pudding': '布丁',
        'papaya_milk': '木瓜牛奶',
        'rice_roll': '飯糰',
        'stinky_tofu': '臭豆腐',
        'oyster_vermicelli': '蚵仔麵線',
        'pepper_bun': '胡椒餅',
        'wheel_cake': '車輪餅',
        'douhua': '豆花',
        'gua_bao': '刈包',
        'tangyuan': '湯圓',
        'aiyu': '愛玉',
        'zongzi': '粽子',
        'mooncake': '月餅',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String foodDescription(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'chicken_cutlet': '夜市人氣王，炸得酥脆再撒上胡椒鹽，有些攤位的雞排比臉還大。',
        'bubble_tea': '1980 年代誕生於台灣的手搖飲，Q 彈的粉圓現在紅遍全世界。',
        'oyster_omelette': '鮮蚵加上地瓜粉漿和雞蛋煎成，淋上甜辣醬是經典吃法。',
        'grilled_squid': '刷上醬料在炭火上烤，還沒走到攤位就先聞到香味。',
        'xiaolongbao': '薄皮裡包著鮮肉和湯汁，咬開前要小心燙口。',
        'beef_noodles': '紅燒或清燉的湯頭配上大塊牛肉，是台灣代表性的麵食。',
        'tanghulu': '水果裹上一層薄薄的糖衣，咬下去又脆又酸甜。',
        'grilled_corn': '一邊烤一邊刷上特製醬料，帶點焦香是好吃的關鍵。',
        'mango_ice': '綿密的冰品鋪上大塊芒果，是台灣夏天最受歡迎的甜點。',
        'sausage_bun': '用糯米腸當麵包夾住台式香腸，再加上蒜片和酸菜。',
        'sweet_potato_balls': '用剪刀壓一壓就會膨起來，外酥內 Q，一口一顆剛剛好。',
        'tea_egg': '用茶葉和滷料慢慢浸煮，蛋白上有漂亮的大理石紋路。',
        'heilun': '源自日本關東煮的魚漿製品，沾上甜辣醬，冬天吃特別暖。',
        'fried_shrimp': '裹粉炸得金黃酥脆，連蝦殼都能一起吃下去。',
        'soft_serve': '綿密的口感在夜市很受歡迎，常見牛奶和抹茶口味。',
        'meat_skewer': '肉串烤得滋滋作響，撒上孜然或胡椒粉一起吃。',
        'egg_cake': '用各種造型的模具烤成小蛋糕，外皮香、裡面鬆軟。',
        'pudding': '滑嫩的雞蛋布丁配上焦糖，有些攤位還會現場烤。',
        'papaya_milk': '新鮮木瓜和牛奶打成的飲品，是夜市常見的果汁攤招牌。',
        'rice_roll': '糯米包著油條、肉鬆和菜脯，台式飯糰一個就很有飽足感。',
        'stinky_tofu': '聞起來臭、吃起來香，炸得外酥內嫩，配上台式泡菜最對味。',
        'oyster_vermicelli': '紅麵線煮成濃稠的湯，加上鮮蚵或大腸，再淋烏醋和蒜泥。',
        'pepper_bun': '貼在炭爐壁上烤的酥皮餅，裡面是滿滿胡椒味的豬肉和青蔥，小心燙口。',
        'wheel_cake': '圓圓的像車輪，常見紅豆和奶油口味，各地叫法不一樣，常吵成話題。',
        'douhua': '嫩嫩的豆花淋上黑糖水，加花生、粉圓，冬天吃熱的、夏天吃冰的。',
        'gua_bao': '白白的饅頭皮夾滷五花肉、酸菜和花生粉，有人叫它台灣漢堡。',
        'tangyuan': '冬至和元宵都要吃，粉紅和白色的小湯圓泡在甜湯裡，象徵團圓。',
        'aiyu': '用愛玉子搓洗出來的果凍，加檸檬汁和冰塊，夏天消暑第一名。',
        'zongzi': '端午節的應景美食，竹葉包著糯米、滷肉、蛋黃和花生，綁成一串一串。',
        'mooncake': '中秋節一定要吃，酥皮裡包蓮蓉或豆沙，切開還有鹹蛋黃。',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get achievement01 => '初逛夜市';

  @override
  String get achievement02 => '通過第 1 攤';

  @override
  String get achievement03 => '連擊高手';

  @override
  String get achievement04 => '在大胃王達成 5 連擊';

  @override
  String get achievement05 => '零失誤';

  @override
  String get achievement06 => '一局完全沒翻錯就過關';

  @override
  String get achievement07 => '火眼金睛';

  @override
  String get achievement08 => '累積零失誤過關 10 次';

  @override
  String get achievement09 => '小有名氣';

  @override
  String get achievement10 => '累積 10 顆星';

  @override
  String get achievement11 => '愛吃鬼';

  @override
  String get achievement12 => '圖鑑收集 10 種小吃';

  @override
  String get achievement13 => '小吃通';

  @override
  String get achievement14 => '圖鑑收集 20 種小吃';

  @override
  String get achievement15 => '夜市常客';

  @override
  String get achievement16 => '累積過關 50 次';

  @override
  String get achievement17 => '全台走透透';

  @override
  String get achievement18 => '通過全部 18 攤';

  @override
  String get achievement19 => '夜市之神';

  @override
  String get achievement20 => '54 顆星全部拿到';

  @override
  String get achievement21 => '開吃！';

  @override
  String get achievement22 => '玩完 1 輪夜市大胃王';

  @override
  String get achievement23 => '吃飽飽';

  @override
  String get achievement24 => '夜市大胃王單輪 50000 分';

  @override
  String get achievement25 => '越吃越順';

  @override
  String get achievement26 => '夜市大胃王單輪 100000 分';

  @override
  String get achievement27 => '吃不停';

  @override
  String get achievement28 => '夜市大胃王單輪吃 200 組';

  @override
  String get achievement29 => '大胃王常客';

  @override
  String get achievement30 => '累積玩 20 輪夜市大胃王';

  @override
  String get achievement31 => '夜市饕客';

  @override
  String get achievement32 => '夜市大胃王單輪 200000 分';

  @override
  String get achievement33 => '三天不缺席';

  @override
  String get achievement34 => '每日挑戰連續 3 天';

  @override
  String get achievement35 => '一週打卡';

  @override
  String get achievement36 => '每日挑戰連續 7 天';

  @override
  String get achievement37 => '兩週老主顧';

  @override
  String get achievement38 => '每日挑戰連續 14 天';

  @override
  String get achievement39 => '月光常客';

  @override
  String get achievement40 => '每日挑戰連續 30 天';

  @override
  String get achievement41 => '配對 30 組小吃';

  @override
  String get achievement42 => '配對 100 組小吃';

  @override
  String get achievement43 => '在大胃王達成 1 次 5 連擊';

  @override
  String get achievement44 => '使用 2 次道具';

  @override
  String get achievement45 => '轉 2 次夜市轉盤';

  @override
  String get achievement46 => '挑戰 1 次每日挑戰';

  @override
  String get achievement47 => '把桌上全部吃光 3 次';

  @override
  String get achievement48 => '進入 2 次大胃王時間';

  @override
  String get achievement49 => '過關 3 次';

  @override
  String get achievement50 => '拿到 1 次三星';

  @override
  String get achievement51 => '零失誤過關 1 次';

  @override
  String get achievement52 => '玩 2 輪夜市大胃王';

  @override
  String get achievement53 => '夜市大胃王單輪 10000 分';

  @override
  String get skin01 => '紅燈籠';

  @override
  String get skin02 => '夜';

  @override
  String get skin03 => '招財金';

  @override
  String get skin04 => '福';

  @override
  String get skin05 => '夜空藍';

  @override
  String get skin06 => '摸麻將';

  @override
  String get skin07 => '發';

  @override
  String get skin08 => '戳戳樂';

  @override
  String get skin09 => '撈金魚';

  @override
  String get skin10 => '射氣球';

  @override
  String get skin11 => '套圈圈';

  @override
  String get skin12 => '夜市燈會';

  @override
  String get skin13 => '開張大吉';

  @override
  String get skin14 => '開';

  @override
  String get skin15 => '全台走透透';

  @override
  String get skin16 => '夜市之神';

  @override
  String get skin17 => '神';

  @override
  String get skin18 => '饕客';

  @override
  String get skin19 => '饕';

  @override
  String get skin20 => '月光常客';

  @override
  String get skin21 => '月';

  @override
  String get skin22 => '小吃王';

  @override
  String get skin23 => '火眼金睛';

  @override
  String get skinBoba => '珍珠奶茶';

  @override
  String get skinFireworks => '夜市煙火';

  @override
  String get skinFriedChicken => '鹹酥雞';

  @override
  String get skinPinball => '彈珠台';

  @override
  String get skinClaw => '夾娃娃';

  @override
  String get skinNeon => '霓虹招牌';

  @override
  String get challenge01 => '連擊加倍日';

  @override
  String get challenge02 => '連擊上限從 ×5 提高到 ×10';

  @override
  String get challenge03 => '快手日';

  @override
  String get challenge04 => '上菜只翻開 1 秒，眼明手快！';

  @override
  String get challenge05 => '吃光日';

  @override
  String get challenge06 => '全部吃光的獎勵 ×3';

  @override
  String get challenge07 => '老闆休假日';

  @override
  String get challenge08 => '老闆休假，沒有提示，全靠自己記';

  @override
  String get challenge09 => '大胃王日';

  @override
  String get challenge10 => '連續配對 3 組就進入大胃王時間';

  @override
  String gear01(Object pairsLeft) {
    return '只差 $pairsLeft 組就收攤了！';
  }

  @override
  String gear02(Object comboCap) {
    return '連擊已經衝到上限 ×$comboCap！';
  }

  @override
  String gear03(Object mistakes) {
    return '這一局翻錯了 $mistakes 次！';
  }

  @override
  String gear04(Object label, Object next) {
    return '$label升到 Lv.$next，';
  }

  @override
  String gear05(Object bonusSecondsValue) {
    return '每局時間 +$bonusSecondsValue 秒';
  }

  @override
  String gear06(Object comboCapValue) {
    return '連擊上限提高到 ×$comboCapValue，分數更高';
  }

  @override
  String gear07(Object currentValue) {
    return '金幣再 +$currentValue%';
  }

  @override
  String gear08(Object previewBonusSecondsValue) {
    return '翻牌記憶多 $previewBonusSecondsValue 秒，更容易記住';
  }

  @override
  String get gear09 => '每局第一次翻錯完全不扣連擊';

  @override
  String get gear10 => '翻錯時連擊只少 1 段，不會歸零';

  @override
  String gear11(Object currentValue) {
    return '全部吃光的獎勵再 +$currentValue%';
  }

  @override
  String get gear12 => '老闆提示的冷卻再少 1 組，卡住時更快拿到提示';

  @override
  String gear13(Object cost) {
    return '（🪙 $cost，現在就升得起）';
  }

  @override
  String gear14(Object cost) {
    return '（🪙 $cost）';
  }

  @override
  String get item01 => '放大鏡';

  @override
  String get item02 => '自動配對一組牌';

  @override
  String get item03 => '沙漏';

  @override
  String get item04 => '時間 +10 秒';

  @override
  String get item05 => '護身符';

  @override
  String get item06 => '大胃王用：下一次翻錯不會中斷連擊';

  @override
  String get item07 => '招財貓';

  @override
  String get item08 => '這一局金幣 ×1.5';

  @override
  String get item09 => '老闆的帽子';

  @override
  String get item10 => '算盤';

  @override
  String get item11 => '攤車';

  @override
  String get item12 => '老花眼鏡';

  @override
  String get item13 => '保溫便當袋';

  @override
  String get item14 => '大胃王背包';

  @override
  String get item15 => '老闆的人情';

  @override
  String get item16 => '（大胃王限定）';

  @override
  String get item17 => '（走透透限定）';

  @override
  String item18(Object value) {
    return '每局時間 +$value 秒';
  }

  @override
  String item19(Object value) {
    return '過關金幣 +$value%';
  }

  @override
  String item20(Object value) {
    return '連擊上限 ×$value';
  }

  @override
  String item21(Object previewBonusSecondsValue) {
    return '翻牌記憶 +$previewBonusSecondsValue 秒';
  }

  @override
  String get item22 => '翻錯時連擊只少 1 段，每局第一次翻錯不扣';

  @override
  String get item23 => '翻錯時連擊只少 1 段，不會歸零';

  @override
  String item24(Object value) {
    return '大胃王全部吃光的獎勵 +$value%';
  }

  @override
  String item25(Object bossHintCooldownCutValue) {
    return '大胃王老闆提示的冷卻少 $bossHintCooldownCutValue 組';
  }

  @override
  String get market01 => '南機場夜市';

  @override
  String get market02 => '台北';

  @override
  String get market03 => '城隍廟夜市';

  @override
  String get market04 => '新竹';

  @override
  String get market05 => '中壢觀光夜市';

  @override
  String get market06 => '桃園';

  @override
  String get market07 => '樂華夜市';

  @override
  String get market08 => '新北';

  @override
  String get market09 => '華西街夜市';

  @override
  String get market10 => '大東夜市';

  @override
  String get market11 => '台南';

  @override
  String get market12 => '文化路夜市';

  @override
  String get market13 => '嘉義';

  @override
  String get market14 => '東大門夜市';

  @override
  String get market15 => '花蓮';

  @override
  String get market16 => '一中街';

  @override
  String get market17 => '台中';

  @override
  String get market18 => '瑞豐夜市';

  @override
  String get market19 => '高雄';

  @override
  String get market20 => '寧夏夜市';

  @override
  String get market21 => '羅東夜市';

  @override
  String get market22 => '宜蘭';

  @override
  String get market23 => '基隆廟口夜市';

  @override
  String get market24 => '基隆';

  @override
  String get market25 => '花園夜市';

  @override
  String get market26 => '六合夜市';

  @override
  String get market27 => '饒河街夜市';

  @override
  String get market28 => '逢甲夜市';

  @override
  String get market29 => '士林夜市';

  @override
  String get app01 => '購買完成，商品已經發放囉！';

  @override
  String get app02 => '夜市翻牌';

  @override
  String achievementsScreen01(Object skinIdValue) {
    return '卡背「$skinIdValue」';
  }

  @override
  String achievementsScreen02(Object reward) {
    return '獲得 $reward';
  }

  @override
  String achievementsScreen03(Object done, Object achievementsLength) {
    return '成就 $done / $achievementsLength';
  }

  @override
  String achievementsScreen04(Object progress, Object target, Object reward) {
    return '$progress / $target・獎勵：$reward';
  }

  @override
  String get achievementsScreen05 => '已領取';

  @override
  String get achievementsScreen06 => '領取';

  @override
  String get daily01 => '廣告目前無法播放，請稍後再試';

  @override
  String daily02(Object emoji, Object label) {
    return '轉到 $emoji $label ×1！';
  }

  @override
  String daily03(Object coins) {
    return '轉到 🪙 $coins！';
  }

  @override
  String get daily04 => '免費轉一次';

  @override
  String daily05(Object adLeft) {
    return '看廣告再轉一次（今天還剩 $adLeft 次）';
  }

  @override
  String get daily06 => '今天的轉盤轉完了，明天再來！';

  @override
  String get daily07 => '夜市轉盤';

  @override
  String daily08(Object coins) {
    return '再領一次簽到獎勵，獲得 🪙 $coins';
  }

  @override
  String daily09(Object coins) {
    return '簽到成功，獲得 🪙 $coins';
  }

  @override
  String get daily10 => '每天提醒你簽到？';

  @override
  String get daily11 => '連續簽到獎勵越來越多。每天晚上 8 點提醒一次，隨時可以在設定裡關掉。';

  @override
  String get daily12 => '不用了';

  @override
  String get daily13 => '好，提醒我';

  @override
  String daily14(Object coins) {
    return '月卡今日獎勵，獲得 🪙 $coins';
  }

  @override
  String get daily15 => '夜市月卡';

  @override
  String daily16(Object monthCardDailyCoins, Object monthCardDaysLeft) {
    return '每天 🪙 $monthCardDailyCoins・還剩 $monthCardDaysLeft 天';
  }

  @override
  String get daily17 => '領取';

  @override
  String get daily18 => '今天已領';

  @override
  String daily19(Object coinsValue) {
    return '獲得 🪙 $coinsValue';
  }

  @override
  String daily20(Object dailyChestCoinsValue, Object emoji, Object label) {
    return '寶箱打開了！獲得 🪙 $dailyChestCoinsValue 和 $emoji $label';
  }

  @override
  String get daily21 => '全部完成寶箱';

  @override
  String get daily22 => '明天再來開新的寶箱';

  @override
  String daily23(Object claimed, Object total, Object dailyChestCoins,
      Object emoji, Object label) {
    return '$claimed / $total 個任務已領・🪙 $dailyChestCoins ＋ $emoji $label';
  }

  @override
  String get daily24 => '已開啟';

  @override
  String get daily25 => '廣告 ×2';

  @override
  String get daily26 => '開啟';

  @override
  String get daily27 => '每日任務';

  @override
  String get daily28 => '連續簽到';

  @override
  String daily29(Object checkInRewardsValue) {
    return '簽到領 🪙 $checkInRewardsValue';
  }

  @override
  String get daily30 => '今天已經簽到了';

  @override
  String daily31(Object _storeValue) {
    return '看廣告再領一次 🪙 $_storeValue';
  }

  @override
  String get daily32 => '今日任務';

  @override
  String daily33(Object progress, Object target, Object coins) {
    return '$progress / $target・獎勵 🪙 $coins';
  }

  @override
  String get daily34 => '已領取';

  @override
  String get endless01 => '夜市大胃王';

  @override
  String get endless02 => '每日挑戰';

  @override
  String get endless03 => '老闆會一直上菜，桌子塞滿就收攤！';

  @override
  String endless04(Object dailyTurnLimit) {
    return '只有 $dailyTurnLimit 翻，每一翻都要算準！';
  }

  @override
  String get endless05 => '開吃！';

  @override
  String get endless06 => '重新開始這一輪？';

  @override
  String endless07(Object score, Object coins) {
    return '這一輪 $score 分、🪙 $coins 會幫你存好。';
  }

  @override
  String endless79(Object score, Object coins) {
    return '🎉 破紀錄了！$score 分、🪙 $coins 會幫你存好。';
  }

  @override
  String get endless08 => '繼續吃';

  @override
  String get endless09 => '重新開始';

  @override
  String get endless10 => '不吃了嗎？';

  @override
  String endless11(Object score) {
    return '每日挑戰一天只能玩一次，現在離開就結束今天的挑戰，以目前的 $score 分記錄。';
  }

  @override
  String get endless12 => '離開';

  @override
  String get endless13 => '廣告目前無法播放，請稍後再試';

  @override
  String get endless14 => '護身符保住了連擊！';

  @override
  String get endless15 => '不一樣，連擊中斷';

  @override
  String endless16(Object missesPerPenalty, Object _servedNoteValue) {
    return '翻錯 $missesPerPenalty 次，老闆加菜！$_servedNoteValue';
  }

  @override
  String endless17(Object missesUntilPenalty) {
    return '翻錯了！再錯 $missesUntilPenalty 次老闆就加菜';
  }

  @override
  String endless17Served(Object missesUntilPenalty) {
    return '翻錯了！再錯 $missesUntilPenalty 次老闆就加菜・老闆上菜';
  }

  @override
  String endless18(Object pairs) {
    return '又上了 $pairs 組菜';
  }

  @override
  String get endless19 => '老闆偷偷告訴你：這兩張是一對！';

  @override
  String get endless20 => '大胃王時間 ';

  @override
  String endless21(
      Object foodName, Object fever, Object lastCombo, Object lastPoints) {
    return '$foodName！$fever$lastCombo 連擊 +$lastPoints';
  }

  @override
  String get endless22 => '・老闆上菜';

  @override
  String endless23(Object head, Object served) {
    return '$head・收錄圖鑑$served';
  }

  @override
  String endless24(Object feverMatches, Object feverMultiplier) {
    return '大胃王時間！接下來 $feverMatches 組分數 ×$feverMultiplier';
  }

  @override
  String endless25(Object bonus) {
    return '全部吃光 +$bonus！記住新的牌';
  }

  @override
  String endless26(Object bonus) {
    return '全部吃光 +$bonus！繼續吃';
  }

  @override
  String endless27(Object dailyTurnLimit) {
    return '$dailyTurnLimit 翻用完，今日挑戰結束！';
  }

  @override
  String get endless28 => '桌子塞滿了，吃不下了！';

  @override
  String get endless29 => '護身符生效：下一次翻錯不會中斷連擊';

  @override
  String get endless30 => '招財貓生效：這一輪金幣 ×1.5';

  @override
  String endless31(Object emoji, Object label) {
    return '$emoji $label用完了';
  }

  @override
  String get endless32 => '取消';

  @override
  String get endless33 => '看廣告領 1 個';

  @override
  String endless34(Object label) {
    return '獲得 1 個$label';
  }

  @override
  String get endless35 => '記住位置！';

  @override
  String get endless36 => '分享失敗，請稍後再試';

  @override
  String get endless37 => '今日挑戰結束';

  @override
  String get endless38 => '新紀錄！吃飽收攤';

  @override
  String get endless39 => '吃飽收攤';

  @override
  String endless40(Object matches, Object bestCombo) {
    return '吃了 $matches 組，最高 $bestCombo 連擊';
  }

  @override
  String endless41(Object allClears) {
    return '全部吃光 $allClears 次';
  }

  @override
  String endless42(Object score) {
    return '總分 $score';
  }

  @override
  String endless43(Object title, Object dailyStreak) {
    return '$title・🔥 連續挑戰 $dailyStreak 天';
  }

  @override
  String get endless44 => '明天換一盤，再來挑戰！';

  @override
  String endless45(Object _bestAtStart) {
    return '刷新最高分！（原本 $_bestAtStart）';
  }

  @override
  String endless46(Object endlessBest) {
    return '最高分 $endlessBest';
  }

  @override
  String endless47(Object coins) {
    return '獲得 🪙 $coins';
  }

  @override
  String endless48(Object aName) {
    return '🏆 成就達成：$aName';
  }

  @override
  String get endless49 => '看廣告金幣 ×2';

  @override
  String endless50(Object endlessGameValue) {
    return '看廣告喝酸梅湯，收掉 $endlessGameValue 張';
  }

  @override
  String get endless51 => '再吃一輪';

  @override
  String get endless52 => '回到首頁';

  @override
  String get endless53 => '強化裝備再挑戰';

  @override
  String endless54(Object value) {
    return '金幣 ×2，獲得 🪙 $value';
  }

  @override
  String endless55(Object endlessGameValue) {
    return '喝了酸梅湯，桌上收掉 $endlessGameValue 張，繼續吃！';
  }

  @override
  String endless56(Object title) {
    return '今日規則：$title';
  }

  @override
  String endless57(Object description) {
    return '$description・不能用道具';
  }

  @override
  String get endless58 => '走透透用';

  @override
  String get endless59 => '已用';

  @override
  String get endless60 => '偷看';

  @override
  String get endless61 => '廣告';

  @override
  String get endless62 => '返回';

  @override
  String get endless63 => '今天每日挑戰的最高分';

  @override
  String get endless64 => '最高分';

  @override
  String get endless65 => '排行榜';

  @override
  String endless66(Object feverMultiplier, Object combo, Object feverLeft) {
    return '🔥 大胃王時間 ×$feverMultiplier・$combo 連擊・剩 $feverLeft 組';
  }

  @override
  String endless67(Object combo) {
    return '×$combo 連擊';
  }

  @override
  String get endless68 => '桌面';

  @override
  String endless69(Object left) {
    return '剩 $left 翻';
  }

  @override
  String endless70(Object turnsUntilServe) {
    return '再翻 $turnsUntilServe 次上菜';
  }

  @override
  String endless71(Object combo) {
    return '$combo 連擊';
  }

  @override
  String get endless72 => '要收攤了嗎？';

  @override
  String endless73(Object coins) {
    return '這輪的 🪙 $coins 會直接發給你。';
  }

  @override
  String get endless74 => '再看看';

  @override
  String endless75(Object count) {
    return '還可以喝酸梅湯，收掉 $count 張繼續吃';
  }

  @override
  String get endless76 => '收攤回首頁';

  @override
  String get widgets05 => '關閉';

  @override
  String get foodGuide01 => '關閉';

  @override
  String foodGuide02(Object foundLength, Object foodsLength) {
    return '小吃圖鑑 $foundLength / $foodsLength';
  }

  @override
  String get foodGuide03 => '尚未收錄';

  @override
  String get game01 => '翻兩張一樣的小吃就能配對';

  @override
  String get game02 => '倒數結束就會蓋牌';

  @override
  String get game03 => '重新開始這一攤？';

  @override
  String get game04 => '這一局的進度不會保存。';

  @override
  String get game05 => '繼續玩';

  @override
  String get game06 => '重新開始';

  @override
  String get game07 => '離開這一攤？';

  @override
  String get game08 => '離開';

  @override
  String get game09 => '廣告目前無法播放，請稍後再試';

  @override
  String get game11 => '不一樣，記住位置再試試';

  @override
  String get game12 => '已滿星';

  @override
  String game13(Object foodName) {
    return '$foodName，配對成功';
  }

  @override
  String game14(Object head) {
    return '$head・收錄圖鑑';
  }

  @override
  String game16(Object hourglassSeconds) {
    return '時間 +$hourglassSeconds 秒';
  }

  @override
  String get game18 => '招財貓生效：這一局金幣 ×1.5';

  @override
  String game19(Object emoji, Object label) {
    return '$emoji $label用完了';
  }

  @override
  String get game20 => '取消';

  @override
  String get game21 => '看廣告領 1 個';

  @override
  String game22(Object label) {
    return '獲得 1 個$label';
  }

  @override
  String get game23 => '記住位置！';

  @override
  String game24(Object levelName) {
    return '收攤！$levelName完成';
  }

  @override
  String game25(Object timeLeft, Object steps) {
    return '剩餘 $timeLeft 秒，用了 $steps 步';
  }

  @override
  String game26(Object earned) {
    return '獲得 🪙 $earned';
  }

  @override
  String game27(Object earned) {
    return '星數進步了！獲得 🪙 $earned';
  }

  @override
  String game28(Object stars) {
    return '星數沒有超過之前的 $stars 顆，這次沒有金幣';
  }

  @override
  String get game29 => '這一攤已經拿滿 3 顆星，重玩沒有金幣';

  @override
  String get game30 => '恭喜逛完所有夜市！';

  @override
  String game31(Object aName) {
    return '🏆 成就達成：$aName';
  }

  @override
  String get game32 => '看廣告，金幣 ×2';

  @override
  String game33(Object _levelIndexValue) {
    return '前往下一攤：$_levelIndexValue';
  }

  @override
  String get game34 => '再玩一次';

  @override
  String get game35 => '回到夜市列表';

  @override
  String game36(Object coins) {
    return '金幣 ×2，獲得 🪙 $coins';
  }

  @override
  String get game37 => '時間到了';

  @override
  String game38(Object pairsLeft) {
    return '還差 $pairsLeft 組就收攤了';
  }

  @override
  String game39(Object reviveSeconds) {
    return '看廣告 +$reviveSeconds 秒繼續';
  }

  @override
  String get game40 => '重新開始這一攤';

  @override
  String get game41 => '強化裝備再挑戰';

  @override
  String game42(Object reviveSeconds) {
    return '多 $reviveSeconds 秒，加油！';
  }

  @override
  String get game43 => '已用';

  @override
  String get game44 => '偷看';

  @override
  String get game45 => '廣告';

  @override
  String get game46 => '返回';

  @override
  String game47(Object value, Object city) {
    return '第 $value 攤・$city';
  }

  @override
  String get game48 => '時間';

  @override
  String get game49 => '已用步數';

  @override
  String get game50 => '大胃王用';

  @override
  String game51(Object coins) {
    return '領 🪙 $coins，前往下一攤';
  }

  @override
  String game52(Object coins) {
    return '領 🪙 $coins，回到夜市列表';
  }

  @override
  String get home01 => '買金幣';

  @override
  String get home02 => '看廣告領金幣';

  @override
  String home03(Object endlessBest) {
    return '最高分 $endlessBest';
  }

  @override
  String get home04 => '無盡挑戰，吃越多分越高';

  @override
  String home05(Object dailyChallengeBest) {
    return '今天 $dailyChallengeBest 分';
  }

  @override
  String get home06 => '夜市走透透';

  @override
  String home07(Object value, Object latestName) {
    return '第 $value 攤・$latestName';
  }

  @override
  String get home08 => '夜市商店';

  @override
  String get home09 => '每日任務';

  @override
  String get home10 => '成就';

  @override
  String get home11 => '圖鑑收集';

  @override
  String get home12 => '玩法說明';

  @override
  String get home13 => '設定';

  @override
  String get home14 => '今天的每日挑戰已經玩過了，明天換一盤再來！';

  @override
  String get home15 => '夜市翻牌';

  @override
  String get home16 => '逛遍台灣夜市，記住每一攤的小吃';

  @override
  String get home17 => '珍珠奶茶';

  @override
  String get howTo01 => '玩法說明';

  @override
  String get howTo02 => '基本玩法';

  @override
  String howTo03(Object previewMemorizeSeconds) {
    return '每一局開始時，所有卡牌會先翻開 $previewMemorizeSeconds 秒讓你記住位置，倒數結束蓋回去後才開始計時。';
  }

  @override
  String get howTo04 => '一次翻開兩張牌，是同一種小吃就配對成功。';

  @override
  String get howTo05 => '不一樣的話牌會蓋回去，記住每張牌的位置是過關的關鍵。';

  @override
  String howTo06(Object points, Object combo) {
    return '連續配對成功會累積連擊，每組得分 $points × 連擊（最高 ×$combo），翻錯就中斷連擊。';
  }

  @override
  String get howTo07 => '夜市走透透';

  @override
  String howTo08(Object levelsLength) {
    return '從南機場夜市逛到士林夜市，共 $levelsLength 攤，越後面時間越緊。';
  }

  @override
  String get howTo09 => '在時間內把牌全部配完就過關，並解鎖下一攤。';

  @override
  String get howTo10 =>
      '剩下超過一半的時間拿 3 顆星、超過 1/4 拿 2 顆星，其餘 1 顆星。翻兩張算 1 步，步數沒有上限，可以挑戰用最少步過關。';

  @override
  String howTo11(Object one, Object two, Object three) {
    return '過關金幣是每組 $one／$two／$three 枚（1／2／3 顆星）。重玩同一攤時，星數進步才有金幣，而且只補差額。';
  }

  @override
  String get howTo12 => '夜市大胃王';

  @override
  String howTo13(Object capacity) {
    return '沒有時間限制，可以慢慢想。桌子有 $capacity 個位子，開局先上一組菜並翻開讓你記。';
  }

  @override
  String get howTo14 => '老闆會一直上菜：每翻一次牌，上菜進度就前進一點，新菜是蓋著上桌的；吃得越多，上得越快。';

  @override
  String howTo15(Object missesPerPenalty) {
    return '每翻錯 $missesPerPenalty 次，老闆會多加一組菜。要上菜時桌子已經塞滿，就吃不下收攤了，挑戰最高分。';
  }

  @override
  String howTo16(Object feverAt, Object feverMatches, Object feverMultiplier) {
    return '連續配對 $feverAt 組進入「大胃王時間」，接下來 $feverMatches 組分數 ×$feverMultiplier，翻錯就結束。';
  }

  @override
  String howTo17(Object allClearBonus) {
    return '把桌上全部吃光有獎勵（第幾次吃光 × $allClearBonus 分），下一波菜會一次上好幾組並翻開讓你記。';
  }

  @override
  String howTo18(Object bossHintAfterMisses, Object bossHintCooldownMatches) {
    return '連續翻錯 $bossHintAfterMisses 次，老闆會偷偷亮出一組對子；提示過後要再配對 $bossHintCooldownMatches 組才會再提示。';
  }

  @override
  String howTo19(Object endlessGameValue) {
    return '桌子塞滿時可以看廣告「喝酸梅湯」，收掉 $endlessGameValue 張牌繼續吃，每輪一次。';
  }

  @override
  String howTo20(Object scorePerCoin) {
    return '金幣是分數 ÷ $scorePerCoin；超過 10 萬分的部分 ÷ 400、超過 30 萬分的部分 ÷ 1000。';
  }

  @override
  String get howTo21 => '道具';

  @override
  String howTo22(Object emoji, Object label, Object description) {
    return '$emoji $label：$description';
  }

  @override
  String get howTo23 =>
      '每一局每種道具只能用一次。用完了可以在商店買，或在遊戲中看廣告免費領 1 個。沙漏是加時間的，只能在夜市走透透用；護身符是保住連擊的，只能在大胃王用。';

  @override
  String get howTo24 => '裝備';

  @override
  String get howTo25 => '在商店用金幣升級，效果永久有效；標示「大胃王限定」或「走透透限定」的只在那個模式有效果。';

  @override
  String howTo26(
      Object emoji, Object label, Object modeTag, Object gearEffectsValue) {
    return '$emoji $label$modeTag：每升一級，每局時間 +$gearEffectsValue 秒。';
  }

  @override
  String howTo27(Object emoji, Object label, Object coinMultiplierValue) {
    return '$emoji $label：每升一級，金幣 +$coinMultiplierValue%。';
  }

  @override
  String howTo28(Object emoji, Object label, Object gearEffectsValue) {
    return '$emoji $label（大胃王限定）：每升一級，連擊上限 +$gearEffectsValue。';
  }

  @override
  String howTo29(Object emoji, Object label, Object gearEffectsValue) {
    return '$emoji $label：每升一級，翻牌記憶時間 +$gearEffectsValue 秒。';
  }

  @override
  String howTo30(Object emoji, Object label) {
    return '$emoji $label（大胃王限定）：Lv.1 翻錯時連擊只少 1 段、不會歸零；Lv.2 每局第一次翻錯完全不扣。';
  }

  @override
  String howTo31(Object emoji, Object label, Object clearBonusMultiplierValue) {
    return '$emoji $label（大胃王限定）：每升一級，全部吃光的獎勵 +$clearBonusMultiplierValue%。';
  }

  @override
  String howTo32(Object emoji, Object label, Object gearEffectsValue) {
    return '$emoji $label（大胃王限定）：每升一級，老闆提示的冷卻少 $gearEffectsValue 組。';
  }

  @override
  String get howTo33 => '看廣告的獎勵';

  @override
  String get howTo34 => '👀 偷看：所有牌翻開 2 秒，每局一次。';

  @override
  String howTo35(Object reviveSeconds) {
    return '⏳ 時間到了：看廣告多 $reviveSeconds 秒繼續，每局一次。';
  }

  @override
  String get howTo36 => '🪙 走透透過關：看廣告金幣 ×2。';

  @override
  String get howTo37 => '更多獎勵';

  @override
  String howTo38(Object dailyTaskCount) {
    return '每日任務：每天 $dailyTaskCount 個任務，走透透、大胃王、每日挑戰和轉盤都有，完成就能領金幣；連續簽到獎勵越來越多。任務和簽到都可以看廣告多領一次。';
  }

  @override
  String get howTo39 => '夜市轉盤：每天免費轉一次，看廣告每天最多再轉 3 次，抽金幣或道具。';

  @override
  String howTo40(Object dailyTurnLimit) {
    return '每日挑戰：一天只能玩一次，大家吃同一盤、都只有 $dailyTurnLimit 翻，翻完就結束。每天還有一條特殊規則（連擊加倍、快手、吃光獎勵 ×3、老闆休假、大胃王日輪流）。為了公平不能用道具和裝備加成；中途離開以當下分數記錄。連續每天挑戰有成就獎勵，30 天送限定卡背。';
  }

  @override
  String get howTo41 => '成就：達成條件領金幣，部分成就送限定卡背。';

  @override
  String get howTo42 => '圖鑑收集：配對過的小吃、撈到的金魚、賺到的金幣收藏都會收錄，看看每一樣的介紹。';

  @override
  String get levelSelect01 => '選擇夜市';

  @override
  String levelSelect02(Object iValue) {
    return '先通過「$iValue」才能解鎖';
  }

  @override
  String levelSelect03(Object levelValue, Object seconds) {
    return '$levelValue 張牌・$seconds 秒';
  }

  @override
  String get licenses01 => '開源授權';

  @override
  String get licenses02 => '夜市翻牌使用了以下開源軟體，感謝這些作者。點選套件可以看授權全文。';

  @override
  String licenses03(Object textsLength) {
    return '$textsLength 份授權';
  }

  @override
  String get settings01 => '沒有通知權限，請到手機的「設定」允許夜市翻牌傳送通知';

  @override
  String get settings02 => '重置遊戲進度？';

  @override
  String get settings03 => '金幣、解鎖的夜市、星數和買過的卡背都會清除，而且無法復原。音樂和音效設定會保留。';

  @override
  String get settings04 => '取消';

  @override
  String get settings05 => '重置';

  @override
  String get settings06 => '已重置遊戲進度';

  @override
  String get settings07 => '設定';

  @override
  String get settings08 => '聲音與震動';

  @override
  String get settings09 => '背景音樂';

  @override
  String get settings10 => '音效';

  @override
  String get settings11 => '震動';

  @override
  String get settings12 => '配對成功時震一下';

  @override
  String get settings13 => '通知';

  @override
  String get settings14 => '每日提醒';

  @override
  String get settings15 => '晚上 8 點提醒簽到、轉盤和月卡，一天最多一則';

  @override
  String get settings15NoShop => '晚上 8 點提醒簽到和轉盤，一天最多一則';

  @override
  String get settings16 => '購買';

  @override
  String get settings17 => '恢復購買';

  @override
  String get settings18 => '已永久移除廣告';

  @override
  String get settings19 => '換手機後拿回「永久移除廣告」';

  @override
  String get settings20 => '隱私權';

  @override
  String get settings21 => '廣告隱私權設定';

  @override
  String get settings22 => '重新選擇是否同意個人化廣告';

  @override
  String get settings23 => '遊戲資料';

  @override
  String get settings24 => '重置遊戲進度';

  @override
  String get settings25 => '關於';

  @override
  String get settings26 => '版本';

  @override
  String get settings27 => '開源授權';

  @override
  String get settingsContact => '聯絡我們';

  @override
  String get settingsContactHint => '問題回報、意見、檢舉都可以寫信給我們';

  @override
  String get settingsContactSubject => '夜市翻牌 意見回饋';

  @override
  String settingsContactBody(String version, String system) {
    return '\n\n\n——\n版本：$version\n系統：$system';
  }

  @override
  String settingsContactFallback(String email) {
    return '這支手機沒有設定寄信 App，請寄信到 $email';
  }

  @override
  String get settingsPrivacy => '隱私權政策';

  @override
  String shop01(Object _storeValue) {
    return '金幣不夠，還差 🪙 $_storeValue';
  }

  @override
  String get shop02 => '去金幣攤';

  @override
  String get shop03 => '領金幣';

  @override
  String get shop04 => '付款處理中，完成後會自動發放';

  @override
  String get shop05 => '購買沒有完成，沒有扣款，請稍後再試';

  @override
  String get shop06 => '連不上商店，請檢查網路後再試一次';

  @override
  String get shop07 => '付款處理中…';

  @override
  String shop08(Object coins) {
    return '購買成功，獲得 🪙 $coins';
  }

  @override
  String shop09(Object monthCardInstantCoins, Object monthCardDailyCoins) {
    return '購買成功，獲得 🪙 $monthCardInstantCoins！每天記得到「每日任務」領 🪙 $monthCardDailyCoins';
  }

  @override
  String shop10(Object starterPackCoins, Object starterPackItemsEach) {
    return '購買成功！獲得 🪙 $starterPackCoins、每種道具各 $starterPackItemsEach 個和限定卡背';
  }

  @override
  String get shop11 => '新手禮包';

  @override
  String get shop12 => '限購一次';

  @override
  String shop13(
      Object starterPackCoins, Object starterPackItemsEach, Object skinName) {
    return '🪙 $starterPackCoins・每種道具各 $starterPackItemsEach 個・限定卡背「$skinName」';
  }

  @override
  String get shop14 => '廣告目前無法播放，請稍後再試';

  @override
  String shop15(Object coins) {
    return '獲得 🪙 $coins';
  }

  @override
  String get shop16 => '看廣告領金幣';

  @override
  String shop17(Object shopAdCoins, Object left) {
    return '每次 🪙 $shopAdCoins・今天還剩 $left 次';
  }

  @override
  String get shop18 => '今天的次數用完了，明天再來';

  @override
  String get shop19 => '看廣告';

  @override
  String get shop20 => '夜市月卡';

  @override
  String get shop21 => '最划算';

  @override
  String shop22(Object monthCardInstantCoins, Object monthCardDays,
      Object monthCardDailyCoins, Object monthCardTotalCoins) {
    return '馬上得到 🪙 $monthCardInstantCoins，之後 $monthCardDays 天每天到「每日任務」領 🪙 $monthCardDailyCoins，共 🪙 $monthCardTotalCoins';
  }

  @override
  String shop23(Object daysLeft) {
    return '月卡剩 $daysLeft 天，現在續購會接在後面';
  }

  @override
  String shop24(Object daysLeft, Object monthCardDays) {
    return '月卡剩 $daysLeft 天，剩 $monthCardDays 天以內才能續購';
  }

  @override
  String get shop25 => '已永久移除廣告，謝謝支持！';

  @override
  String get shop26 => '恢復購買中…';

  @override
  String shop27(Object skinName) {
    return '完成成就「$skinName」就能獲得';
  }

  @override
  String get shop28 => '新手禮包限定卡背，到「金幣攤」分頁看看';

  @override
  String shop29(Object skinName) {
    return '解鎖「$skinName」，已經換上了';
  }

  @override
  String get shop30 => '夜市商店';

  @override
  String get shop31 => '道具';

  @override
  String get shop32 => '裝備';

  @override
  String get shop33 => '卡背';

  @override
  String get shop34 => '金幣攤';

  @override
  String get shop35 => '請稍候，不要關閉 App';

  @override
  String shop36(Object label, Object itemCountValue) {
    return '$label（持有 $itemCountValue）';
  }

  @override
  String get shop37 => '已達最高等級';

  @override
  String shop38(Object effectValue) {
    return '下一級：$effectValue';
  }

  @override
  String get shop39 => '滿級';

  @override
  String get shop40 => '使用中';

  @override
  String get shop41 => '換上';

  @override
  String get shop42 => '🏆 成就獎勵';

  @override
  String get shop43 => '🎁 新手禮包';

  @override
  String get shop44 => '永久移除廣告';

  @override
  String get shop46 => '已購買';

  @override
  String get shop47 => '買金幣';

  @override
  String get shop48 =>
      '購買的金幣、月卡和招牌重置券存在這支手機裡，刪除 App 或換手機後不會保留。「永久移除廣告」換手機後可以按下面的「恢復購買」取回。';

  @override
  String get shop49 => '恢復購買';

  @override
  String shopPackBonus(Object percent) {
    return '多送 $percent%';
  }

  @override
  String get shopPackBasic => '基本方案';

  @override
  String get splash01 => '夜市翻牌';

  @override
  String get splash02 => '翻開每一攤的好味道';

  @override
  String get splash03 => '．';

  @override
  String get splash04 => '開市囉！';

  @override
  String splash05(Object dotsValue) {
    return '攤位準備中$dotsValue';
  }

  @override
  String get purchase01 => '一把零錢';

  @override
  String get purchase02 => '小紅包';

  @override
  String get purchase03 => '錢袋';

  @override
  String get purchase04 => '聚寶盆';

  @override
  String get purchase05 => '金元寶箱';

  @override
  String get purchase06 => '老闆的錢櫃';

  @override
  String get reminder01 => '月卡的金幣';

  @override
  String get reminder02 => '簽到獎勵';

  @override
  String get reminder03 => '免費轉盤';

  @override
  String get reminder04 => '夜市開張囉！';

  @override
  String reminder05(Object pendingValue) {
    return '今天的$pendingValue還沒領，快來領！';
  }

  @override
  String get reminder06 => '月卡今天的金幣、簽到和免費轉盤都等你來領！';

  @override
  String get reminder07 => '今天的簽到和免費轉盤等你來領，順便挑戰每日挑戰！';

  @override
  String get reminder08 => '每日提醒';

  @override
  String get reminder09 => '每天提醒還沒領的獎勵';

  @override
  String share01(Object title, Object score) {
    return '我在《夜市翻牌》的$title吃了 $score 分！你能吃多少？';
  }

  @override
  String get share02 => '夜市翻牌';

  @override
  String get share03 => '🎉 新紀錄！';

  @override
  String share04(Object matches, Object bestCombo) {
    return '吃了 $matches 組・最高 $bestCombo 連擊';
  }

  @override
  String share05(Object allClears) {
    return '全部吃光 $allClears 次';
  }

  @override
  String get share06 => '你能吃多少？';

  @override
  String get card01 => '蓋著的卡片';

  @override
  String get coin01 => '金幣';

  @override
  String get widgets01 => '廣告';

  @override
  String get widgets02 => '分享成績';

  @override
  String get widgets03 => '記住所有卡牌！';

  @override
  String get scaffold01 => '買金幣';

  @override
  String get restore01 => '恢復購買？';

  @override
  String get restore02 =>
      '會向商店查詢你買過的永久項目，拿回「永久移除廣告」和新手禮包的限定卡背。\n\n金幣、道具和月卡用掉就沒了，換手機或重裝後無法恢復。';

  @override
  String get restore03 => '取消';

  @override
  String get restore04 => '恢復';

  @override
  String get restore05 => '金幣攤即將開放，敬請期待';

  @override
  String get restore06 => '已恢復永久移除廣告和限定卡背（金幣、道具和月卡無法恢復）';

  @override
  String get restore07 => '沒有可以恢復的永久項目（金幣、道具和月卡無法恢復）';

  @override
  String get update01 => '夜市有新版本囉！';

  @override
  String get update02 => '這個版本已經停止支援，請更新到最新版本再繼續玩。\n\n你的遊戲進度都保存在手機裡，更新後不會不見。';

  @override
  String get update03 => '前往更新';

  @override
  String get home18 => '排行榜';

  @override
  String get home19 => '開吃';

  @override
  String home20(int days) {
    return '連續 $days 天 🔥';
  }

  @override
  String share07(int month, int day, Object rule) {
    return '夜市翻牌 每日挑戰 $month/$day $rule';
  }

  @override
  String share08(int score, int matches, int bestCombo) {
    return '🏆 $score 分｜🍢 $matches 組｜🔥 最高 $bestCombo 連擊';
  }

  @override
  String share09(Object url) {
    return '你能贏我嗎？👉 $url';
  }

  @override
  String get widgets04 => '分享圖片';

  @override
  String get daily35 => '移除廣告福利';

  @override
  String daily36(Object coins) {
    return '移除廣告今日獎勵，獲得 🪙 $coins';
  }

  @override
  String daily37(Object coins) {
    return '每天 🪙 $coins・永久有效';
  }

  @override
  String shop50(Object coins) {
    return '不再自動跳出插頁廣告，而且每天可以到「每日任務」領 🪙 $coins。想要偷看、續命、金幣 ×2 時，仍然可以自己選擇看廣告領獎勵。';
  }

  @override
  String get shop51 => '金幣不夠嗎？新手禮包每人限購一次，是最划算的方案。';

  @override
  String get shop52 => '先不用';

  @override
  String get endless77 => '看廣告再來一輪，開局就是大胃王時間';

  @override
  String endless78(Object feverMatches, Object feverMultiplier) {
    return '開局大胃王時間！前 $feverMatches 組分數 ×$feverMultiplier';
  }

  @override
  String get home21 => '開始遊戲';

  @override
  String get home22 => '逛夜市・玩翻牌・顧攤位';

  @override
  String get home23 => '出發';

  @override
  String get settings28 => '玩法說明';

  @override
  String get settings29 => '翻牌、道具和各種玩法怎麼玩';

  @override
  String get settings30 => '遊戲';

  @override
  String get street01 => '夜市街';

  @override
  String get street02 => '夜市入口';

  @override
  String get street03 => '我的攤位';

  @override
  String get street04 => '記憶翻牌攤';

  @override
  String get street05 => '撈金魚';

  @override
  String get street06 => '射氣球';

  @override
  String get street07 => '套圈圈';

  @override
  String get street08 => '彈珠台';

  @override
  String get street09 => '即將開張';

  @override
  String get street11 => '你';

  @override
  String get street12 => '翻開兩張一樣的小吃就能吃掉，三種玩法任你挑：';

  @override
  String get street13 => '大胃王';

  @override
  String get street14 => '每日挑戰';

  @override
  String get street15 => '走透透';

  @override
  String get street17 => '還沒挑戰過';

  @override
  String get street19 => '客人會自己上門，記得回來領收入、升級攤車。';

  @override
  String get street21 => '往左走';

  @override
  String get street22 => '往右走';

  @override
  String get street23 => '這攤還沒開張，之後會陸續開放更多夜市小遊戲。';

  @override
  String get street24 => '攤位';

  @override
  String get street25 => '翻牌';

  @override
  String get street26 => '金魚';

  @override
  String get street27 => '氣球';

  @override
  String get street28 => '套圈';

  @override
  String get street29 => '彈珠';

  @override
  String street30(int cost) {
    return '開一間自己的雞排店！開張費 🪙 $cost，客人上門就有金幣，翻牌翻到雞排可以補食材。';
  }

  @override
  String get street31 => '進攤位';

  @override
  String street16(int score) {
    return '最高 $score';
  }

  @override
  String street18(int level) {
    return '第 $level 攤';
  }

  @override
  String street20(int coins) {
    return '進攤位・可領 🪙 $coins';
  }

  @override
  String get stall02 => '人氣';

  @override
  String get stall03 => '熱鬧滾滾';

  @override
  String get stall04 => '普普通通';

  @override
  String get stall05 => '冷冷清清';

  @override
  String get stall06 => '攤位收入';

  @override
  String stall07(int hours, int minutes, int max) {
    return '已營業 $hours 小時 $minutes 分・最多累積 $max 小時';
  }

  @override
  String stall08(int coins) {
    return '每小時約 🪙 $coins';
  }

  @override
  String get stall09 => '看廣告領 2 倍';

  @override
  String get stall10 => '領取';

  @override
  String stall11(int coins) {
    return '領到 🪙 $coins！';
  }

  @override
  String get stall12 => '廣告還沒準備好，等一下再試試';

  @override
  String stall13(int level) {
    return '攤車 Lv.$level';
  }

  @override
  String stall14(int price, int stock) {
    return '每份 🪙 $price・食材最多 $stock 份';
  }

  @override
  String stall15(int cost) {
    return '🪙 $cost 升級';
  }

  @override
  String get stall16 => '已滿級';

  @override
  String stall17(int count, int max) {
    return '雞排口味 $count/$max';
  }

  @override
  String get stall18 => '口味越多，人氣值上限越高';

  @override
  String stall19(int cost) {
    return '🪙 $cost 上架';
  }

  @override
  String get stall20 => '已滿';

  @override
  String stall21(int stock, int max) {
    return '食材 $stock/$max';
  }

  @override
  String stall22(Object match) {
    return '翻牌翻到一對雞排補 $match 份';
  }

  @override
  String get stall23 => '去翻牌補貨';

  @override
  String get stall24 => '金幣不夠，去翻牌賺金幣吧！';

  @override
  String get stall25 => '選一種新口味上架';

  @override
  String get stall26 => '所有口味都上架了！';

  @override
  String stall27(Object name) {
    return '$name上架了！';
  }

  @override
  String stall28(int level, int price) {
    return '升到 Lv.$level！每份賣 🪙 $price';
  }

  @override
  String get stall30 => '沒東西吃…';

  @override
  String get stall31 => '好冷清喔…';

  @override
  String get stall32 => '今日售完';

  @override
  String get stall33 => '還沒有收入，客人正在路上';

  @override
  String get stall34 => '幫攤位取名字';

  @override
  String get stall36 => '取消';

  @override
  String get stall37 => '好';

  @override
  String get stallTabManage => '經營';

  @override
  String get stallTabRival => '擂台';

  @override
  String get stallTabDecor => '裝潢';

  @override
  String flavorName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'original': '原味',
        'saltPepper': '椒鹽',
        'spicy': '香辣',
        'plum': '梅子',
        'cheese': '起司',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String flavorDish(Object flavor) {
    return '$flavor雞排';
  }

  @override
  String cookPickCan(Object food) {
    return '客人要「$food」，拿哪一罐？';
  }

  @override
  String cookWrongCan(Object flavor) {
    return '拿錯了！客人要的是$flavor';
  }

  @override
  String stallRestocked(Object head, Object count) {
    return '$head・雞排食材 +$count';
  }

  @override
  String portions(String count) {
    String _temp0 = intl.Intl.selectLogic(
      count,
      {
        '1': '一份',
        '2': '兩份',
        '3': '三份',
        '4': '四份',
        '5': '五份',
        '6': '六份',
        '7': '七份',
        '8': '八份',
        '9': '九份',
        '10': '十份',
        'other': '$count 份',
      },
    );
    return '$_temp0';
  }

  @override
  String stallNextCustomer(Object time) {
    return '下一位客人 $time 後上門';
  }

  @override
  String cookPortion(Object portion, Object count, Object step) {
    return '第 $portion/$count 份・第 $step/2 步';
  }

  @override
  String cookGrades(Object perfect, Object good, Object poor) {
    return '完美 $perfect 份・不錯 $good 份・失手 $poor 份';
  }

  @override
  String cookDone(Object done, Object count) {
    return '已炸好 $done/$count 份';
  }

  @override
  String orderMixed(Object list) {
    return '我要$list！';
  }

  @override
  String get stall39 => '裝潢攤位';

  @override
  String get stall40 => '換招牌、燈串和擺飾，還能提高人氣上限';

  @override
  String get stall41 => '去裝潢';

  @override
  String get stall42 => '招牌';

  @override
  String get stall43 => '燈串';

  @override
  String get stall44 => '擺飾';

  @override
  String stall45(int cost) {
    return '🪙 $cost 購買';
  }

  @override
  String get stall46 => '使用';

  @override
  String get stall47 => '使用中';

  @override
  String get stall48 => '收起來';

  @override
  String get stall49 => '手刻木匾';

  @override
  String get stall50 => '復古燈箱';

  @override
  String get stall51 => '霓虹招牌';

  @override
  String get stall52 => '彩旗燈泡';

  @override
  String get stall53 => '燈籠串';

  @override
  String get stall54 => '星月燈串';

  @override
  String get stall55 => '金桔盆栽';

  @override
  String get stall56 => '招財貓';

  @override
  String get stall57 => '扭蛋機';

  @override
  String stall58(Object name) {
    return '升級成$name！';
  }

  @override
  String get stall59 => '大攤車';

  @override
  String get stall60 => '小店面';

  @override
  String get stall61 => '排隊名店';

  @override
  String get stallLookOldShop => '老字號店舖';

  @override
  String get stallLookGoldTower => '金瓦樓閣';

  @override
  String get stallLookBrickHouse => '紅磚街屋';

  @override
  String get stallLookBaroque => '巴洛克洋樓';

  @override
  String get stallLookNeon => '霓虹雞排樓';

  @override
  String get stallLookPagoda => '金頂寶塔';

  @override
  String get stallLookHeadquarters => '雞排總部';

  @override
  String get street32 => '這攤還沒開耶。';

  @override
  String get street33 => '嗯…沒什麼新鮮的。';

  @override
  String get street34 => '看起來不錯，下次來吃！';

  @override
  String get street35 => '哇，好香！排隊排隊！';

  @override
  String get street36 => '來玩翻牌囉！';

  @override
  String get street37 => '我也來翻一下！';

  @override
  String get street38 => '今天一定要破紀錄！';

  @override
  String get street39 => '翻牌最好玩了！';

  @override
  String get street40 => '記憶力大考驗！';

  @override
  String get street41 => '看我一次翻對！';

  @override
  String get street42 => '這攤什麼時候開啊？';

  @override
  String get street43 => '好期待喔！';

  @override
  String get street44 => '下次再來看看。';

  @override
  String get street45 => '咦？這攤還沒營業。';

  @override
  String get street46 => '好冷清喔，去別攤看看。';

  @override
  String get street47 => '今天好像沒什麼東西。';

  @override
  String get street48 => '老闆，來一份！';

  @override
  String get street49 => '這攤好熱門！';

  @override
  String get street50 => '聞起來還不錯耶。';

  @override
  String get street51 => '等等再來買！';

  @override
  String get street52 => '尚未開張';

  @override
  String get street53 => '賣完了';

  @override
  String street54(String level) {
    return '人氣：$level';
  }

  @override
  String get street55 => '熱門';

  @override
  String get street56 => '普通';

  @override
  String get street57 => '冷清';

  @override
  String get tutorial01 => '來逛夜市吧！';

  @override
  String get tutorial02 => '先從「大胃王」開始！';

  @override
  String get tutorial03 => '點第一攤開始玩';

  @override
  String get tutorial04 => '翻開兩張一樣的小吃就能吃掉！';

  @override
  String get tutorial05 => '跳過教學';

  @override
  String get street58 => '可以開張了！';

  @override
  String street59(int cost) {
    return '🪙 $cost 開張';
  }

  @override
  String street60(int cost, int coins) {
    return '存到 🪙 $cost 就能開張（$coins/$cost）';
  }

  @override
  String get street61 => '開張囉！客人很快就會上門';

  @override
  String levelSelect04(int cost) {
    return '存到 🪙 $cost 了！回夜市街開一間自己的攤位吧';
  }

  @override
  String get street62 => '開張大吉！';

  @override
  String get street63 => '哇，夜市好熱鬧！';

  @override
  String get street64 => '這就是我的攤位，\n今天開始準備開店！';

  @override
  String street65(int cost) {
    return '開張要 🪙 $cost，\n先去翻牌賺金幣吧！';
  }

  @override
  String get street66 => '金幣存夠了，來開張吧！';

  @override
  String get street67 => '跳過';

  @override
  String get fish01 => '按住水面，放下紙網';

  @override
  String get fish02 => '慢慢靠近，等魚游進網子再放開';

  @override
  String get fish03 => '紙泡久了會破，動太快魚會嚇跑';

  @override
  String get fish04 => '紙網';

  @override
  String fish05(int count, int coins) {
    return '一次 $count 隻！ +$coins';
  }

  @override
  String fish06(Object name, int coins) {
    return '$name +$coins';
  }

  @override
  String fish07(int left) {
    return '破了！還有 $left 支';
  }

  @override
  String get fish08 => '紙網都破了';

  @override
  String get fish09 => '收網囉！';

  @override
  String get fish10 => '魚兒都溜走了';

  @override
  String fish11(Object name, int count) {
    return '$name ×$count';
  }

  @override
  String fish12(int count, int coins) {
    return '$count 隻，🪙 $coins';
  }

  @override
  String get fish13 => '紙網輕輕放，等魚自己游過來';

  @override
  String get fish14 => '新紀錄！';

  @override
  String fish15(int best) {
    return '個人紀錄：$best 隻';
  }

  @override
  String fish16(int coins) {
    return '領 🪙 $coins，再撈一次';
  }

  @override
  String get fish17 => '再撈一次';

  @override
  String get fish18 => '回到夜市街';

  @override
  String get fish19 => '紅金魚';

  @override
  String get fish20 => '花金魚';

  @override
  String get fish21 => '黑金魚';

  @override
  String get fish22 => '黃金魚';

  @override
  String get fish23 => '拿紙網撈金魚換金幣！一次三支，破了就收攤';

  @override
  String get fish24 => '開始撈金魚';

  @override
  String fish25(int best) {
    return '個人紀錄：一局 $best 隻';
  }

  @override
  String get howToFish1 => '按住水面放下紙網，拖到金魚旁邊，放開就撈起來。';

  @override
  String howToFish2(int nets, int seconds) {
    return '一局 $nets 支紙網、最多 $seconds 秒，第一次放下紙網才開始計時。';
  }

  @override
  String get howToFish3 => '紙泡在水裡會變薄，移動越多薄得越快；魚越重越容易破。';

  @override
  String howToFish4(int red, int calico, int black, int gold) {
    return '紅金魚 $red、花金魚 $calico、黑金魚 $black、稀有的黃金魚 $gold 枚金幣；一次撈多隻有加碼。撈金魚攤升級後會出現更多種魚，越稀有越值錢。';
  }

  @override
  String get modes01 => '桌子塞滿前，吃越多越好';

  @override
  String get modes02 => '一天一次，每天規則都不一樣';

  @override
  String get modes03 => '一攤一攤闖關，收集星星';

  @override
  String get stall62 => '收入王排行榜';

  @override
  String get shop53 => '夜市攤位';

  @override
  String get shop54 => '道具・裝備・卡背';

  @override
  String get item26 => '備用紙網';

  @override
  String get item27 => '這一局多 1 支紙網';

  @override
  String get item28 => '厚紙網';

  @override
  String get item29 => '這一局紙網比較耐泡、不容易破';

  @override
  String get fish26 => '用道具（這局不列入排行榜）';

  @override
  String get fish27 => '看廣告領';

  @override
  String get fish28 => '多一支紙網！';

  @override
  String get fish29 => '換上厚紙網！';

  @override
  String get fish30 => '這局用了道具，不列入排行榜';

  @override
  String get shop55 => '撈金魚攤';

  @override
  String get shop56 => '魚飼料・補網膠帶・大網框・網框造型';

  @override
  String rank01(int done, int total) {
    return '成就 $done/$total';
  }

  @override
  String get rank02 => '夜市大胃王最高分';

  @override
  String get rank03 => '每日挑戰（今天）';

  @override
  String get rank04 => '撈金魚最高分';

  @override
  String get rankBalloons => '射氣球最高分';

  @override
  String get rankRings => '套圈圈最高分';

  @override
  String get rankPinball => '彈珠台最高分';

  @override
  String get rank05 => '攤位收入王';

  @override
  String rank06(int value) {
    return '我的最佳：$value';
  }

  @override
  String rank07(int value) {
    return '我的累計：🪙 $value';
  }

  @override
  String get rank08 => '還沒有紀錄';

  @override
  String get rank09 => '點一下看全世界排名（Game Center）';

  @override
  String get rank10 => '看全部排行榜';

  @override
  String get tutorial06 => '過關拿星星，每攤最多 3 顆，看你能集滿幾顆！';

  @override
  String get tutorial07 => '金幣可以買道具、裝潢攤位，按＋可以買金幣';

  @override
  String get tutorial08 => '商店買道具和卡背，每日任務領金幣，排行榜跟全世界比高分';

  @override
  String get tutorial09 => '商店買道具和卡背，每日任務領金幣，達成成就拿獎勵';

  @override
  String get tutorial10 => '圖鑑收集小吃、金魚和金幣收藏，忘了怎麼玩就看玩法說明';

  @override
  String get tutorial11 => '下一步';

  @override
  String get tutorial12 => '知道了';

  @override
  String get street68 => '金幣攤';

  @override
  String get street69 => '金幣';

  @override
  String get street70 =>
      '快來金幣攤補充，馬上回去逛夜市吧！\n買道具、強化裝備、裝潢攤位、換新卡背\n每日簽到、轉盤、看廣告也能領，即將推出更多新品！';

  @override
  String get rival01 => '本週擂台';

  @override
  String get rival02 => '雞排阿伯';

  @override
  String get rival03 => '冰店阿嬤';

  @override
  String get rival04 => '魷魚哥';

  @override
  String get rival05 => '珍奶妹';

  @override
  String get rival06 => '「少年仔，這禮拜看誰賣得多！」';

  @override
  String get rival07 => '「阿嬤做四十年了，你慢慢學。」';

  @override
  String get rival08 => '「我的炭火可是很旺的喔！」';

  @override
  String get rival09 => '「我的客人都在排隊，你呢？」';

  @override
  String rival10(int days, int hours) {
    return '還剩 $days 天 $hours 小時';
  }

  @override
  String get rival11 => '剩不到 1 小時';

  @override
  String get rival12 => '你';

  @override
  String rival13(int portions, String medal, int coins) {
    return '再賣 $portions 份雞排就能拿$medal（🪙 $coins）';
  }

  @override
  String rival14(int coins) {
    return '大勝！下週一來領 🪙 $coins';
  }

  @override
  String get rival15 => '🥉 雖敗猶榮';

  @override
  String rival28(int coins, String name) {
    return '差 🪙 $coins 就追上$name了！';
  }

  @override
  String get rival16 => '🥈 小贏';

  @override
  String get rival17 => '🥇 大勝';

  @override
  String get rival18 => '上週擂台結果';

  @override
  String get rival19 => '這次沒達標，下週再拚！';

  @override
  String rival20(int coins) {
    return '領取 🪙 $coins';
  }

  @override
  String get rival21 => '好，下週再來';

  @override
  String get rival22 => '👑 夜市新霸主';

  @override
  String get rival23 => '領攤位收入就會算進擂台（做菜小費、看廣告多拿的不算）';

  @override
  String get rival24 => '⚔️ 擂台中';

  @override
  String get rival25 => '👑 領先';

  @override
  String rival26(int coins) {
    return '領到擂台獎勵 🪙 $coins！';
  }

  @override
  String get rival27 => '大勝，本週稱號「夜市新霸主」';

  @override
  String get event01 => '警察來了！';

  @override
  String event02(int count) {
    return '快把 $count 樣東西收進推車！';
  }

  @override
  String get event03 => '躲過了！';

  @override
  String get event04 => '反應真快，警察沒抓到你！';

  @override
  String get eventPoliceRun => '快溜！';

  @override
  String get eventPoliceReward => '機靈獎';

  @override
  String get eventPoliceTaken => '被沒收';

  @override
  String get event05 => '被抓到了…';

  @override
  String event06(int minutes) {
    return '暫停營業 $minutes 分鐘，先休息一下吧';
  }

  @override
  String get event07 => '好';

  @override
  String get event08 => '網紅來打卡！';

  @override
  String get event09 => '網紅幫你拍照上傳了，好多人想來吃！';

  @override
  String get event10 => '觀光團來了！';

  @override
  String get event11 => '收入放進攤位了，記得去領！';

  @override
  String get event12 => '可惜食材賣完了…快去翻牌補貨！';

  @override
  String event13(int minutes) {
    return '暫停營業・還剩 $minutes 分';
  }

  @override
  String event14(int minutes) {
    return '📸 網紅加持中，客人加倍・還剩 $minutes 分';
  }

  @override
  String get event15 => '暫停營業';

  @override
  String get event16 => '老闆被警察趕走了，晚點再來';

  @override
  String get event17 => '嗶嗶！這裡不能擺攤！';

  @override
  String get event18 => '咦？人呢？';

  @override
  String get event19 => '哇！警察來了！';

  @override
  String event20(int minutes) {
    return '沒收！$minutes 分鐘後再來擺！';
  }

  @override
  String get eventReopenAd => '▶ 看廣告，馬上復業';

  @override
  String get eventReopenDone => '復業了！客人又上門囉';

  @override
  String get event21 => '嘿嘿，跑得快！';

  @override
  String get event22 => '嗚嗚…我的錢…';

  @override
  String get event23 => '哇～好像很好吃！';

  @override
  String get event24 => '等等就上傳，拜拜～';

  @override
  String get event25 => '是網紅耶！';

  @override
  String get street71 => '買到了！';

  @override
  String get event26 => '網紅推薦的就是這攤！';

  @override
  String get event27 => '先拍照打卡📸';

  @override
  String get event28 => '排隊也值得！';

  @override
  String get event29 => '夜市現場直擊！';

  @override
  String get street72 => '好香喔～';

  @override
  String get seatLine1 => '外酥內嫩！';

  @override
  String get seatLine2 => '呼～好燙好燙！';

  @override
  String get seatLine3 => '這家真的好吃～';

  @override
  String get streetSeeSit => '好香喔，坐下來吃吧！';

  @override
  String get streetSeeQueue => '咦，好香！去排隊～';

  @override
  String get street74 => '趁熱吃～';

  @override
  String get street75 => '下次還要來！';

  @override
  String get event30 => '各位團員，這攤超有名喔！';

  @override
  String get event31 => '哇，好多人！';

  @override
  String get event32 => '我要一份！';

  @override
  String get event33 => '好香喔～';

  @override
  String get event34 => '拍照拍照📸';

  @override
  String get event35 => '老闆，十份！';

  @override
  String get event36 => '賣完了？下次再來吧！';

  @override
  String get event37 => '下一站，出發！';

  @override
  String event38(int want, int portions) {
    return '觀光團想買 $want 份，庫存只剩 $portions 份…快去翻牌補貨！';
  }

  @override
  String get eventStarPerk => '客人加倍';

  @override
  String eventStarHours(int hours) {
    return '$hours 小時';
  }

  @override
  String eventTourSold(int portions) {
    return '賣出 $portions 份';
  }

  @override
  String event39(int portions) {
    return '只剩 $portions 份了…';
  }

  @override
  String get event40 => '那就全部包了！';

  @override
  String get event41 => '不好意思，賣完了…';

  @override
  String get street76 => '撈到一隻了！';

  @override
  String get street77 => '紙網又破了啦～';

  @override
  String get street78 => '這隻好大！';

  @override
  String get street79 => '金魚好可愛～';

  @override
  String get street80 => '再撈一次！';

  @override
  String get street81 => '換點金幣來玩！';

  @override
  String get street82 => '金幣攤好閃喔～';

  @override
  String get street83 => '存錢買裝備！';

  @override
  String get street84 => '金幣越多越好！';

  @override
  String get street85 => '今天來換一包！';

  @override
  String get guide01 => '小吃';

  @override
  String get guide02 => '金魚';

  @override
  String get guide03 => '金幣';

  @override
  String get guide06 => '尚未撈到';

  @override
  String get guide08 => '水盆裡最多的就是牠，游得不快，新手最好撈。';

  @override
  String get guide09 => '紅白黑花紋的花金魚，游得比紅金魚快一點。';

  @override
  String get guide10 => '圓滾滾的黑金魚又大又重，撈起來紙網容易破。';

  @override
  String get guide11 => '難得一見的黃金魚，游得超快，撈到很幸運！';

  @override
  String get guide13 => '一枚金幣';

  @override
  String get guide14 => '銀幣塔';

  @override
  String get guide15 => '金幣塔';

  @override
  String get guide16 => '錢袋';

  @override
  String get guide17 => '金條';

  @override
  String get guide18 => '寶箱';

  @override
  String get guide19 => '第一枚亮晶晶的金幣，夜市生活從這裡開始！';

  @override
  String get guide20 => '疊得高高的銀幣，零錢越存越多。';

  @override
  String get guide21 => '金幣疊成一座塔，小心別碰倒！';

  @override
  String get guide22 => '沉甸甸的一袋錢，綁緊一點才不會掉出來。';

  @override
  String get guide23 => '閃閃發亮的金條，夜市大亨的象徵。';

  @override
  String get guide24 => '滿滿金幣和寶石的寶箱，夜市傳說級收藏！';

  @override
  String guide04(int found, int total) {
    return '金魚圖鑑 $found / $total';
  }

  @override
  String guide05(int found, int total) {
    return '金幣收藏 $found / $total';
  }

  @override
  String guide07(int count) {
    return '撈到 $count 隻';
  }

  @override
  String guide12(int count, int coins) {
    return '撈到 $count 隻・每隻 🪙 $coins';
  }

  @override
  String guide25(String target) {
    return '累計 🪙 $target';
  }

  @override
  String guide26(String earned) {
    return '累計賺過 🪙 $earned';
  }

  @override
  String guide27(String target) {
    return '累計賺到 🪙 $target 解鎖';
  }

  @override
  String cook01(Object count, Object food) {
    return '客人點了$count$food！';
  }

  @override
  String cook02(Object time, Object tip) {
    return '還剩 $time・完美小費 🪙 $tip';
  }

  @override
  String get cook03 => '炸雞排';

  @override
  String cook04(Object count, Object food) {
    return '我要$count$food！';
  }

  @override
  String cook05(int step) {
    return '第 $step/2 步';
  }

  @override
  String get cook06 => '按「下鍋」開始炸，炸到金黃酥脆就按「起鍋」！';

  @override
  String get cook07 => '下鍋';

  @override
  String get cook08 => '起鍋！';

  @override
  String cook09(int count) {
    return '粉罐擺到雞排正上方時按「撒」，一共撒 $count 下！';
  }

  @override
  String get cook10 => '撒！';

  @override
  String cook11(String food) {
    return '按住倒$food，倒到紅線就放開！只能倒一次喔';
  }

  @override
  String get cook12 => '按住倒';

  @override
  String get cook13 => '封好膜了！快點杯子搖一搖，把量表集滿！';

  @override
  String get cook14 => '點我搖！';

  @override
  String get cook15 => '完美！';

  @override
  String get cook16 => '還不錯';

  @override
  String get cook17 => '失手了…';

  @override
  String get cook18 => '還沒熟…';

  @override
  String get cook19 => '炸焦了！';

  @override
  String get cook20 => '滿出來了！';

  @override
  String get cook21 => '撒中！';

  @override
  String get cook22 => '沒撒到…';

  @override
  String get cook23 => '完美出餐！';

  @override
  String get cook24 => '出餐囉！';

  @override
  String get cook25 => '勉強出餐…';

  @override
  String get cook26 => '客人：「太好吃了吧！下次還來！」';

  @override
  String get cook27 => '客人：「還不錯，謝啦～」';

  @override
  String get cook28 => '客人：「呃…算了，還是謝謝你。」';

  @override
  String cook29(int tip) {
    return '小費 🪙 $tip';
  }

  @override
  String get cook31 => '回攤位';

  @override
  String get cook33 => '客人等不及先走了…';

  @override
  String get cook35 => '搖飲料';

  @override
  String cook37(int cost) {
    return '金幣不夠，做這道菜要 🪙 $cost';
  }

  @override
  String cook38(Object count) {
    return '食材不夠，還差 $count 份，先去翻牌補貨！';
  }

  @override
  String cook39(Object cost, Object count) {
    return '成本 🪙 $cost＋食材 $count 份';
  }

  @override
  String cook40(Object cost, Object count) {
    return '成本 −🪙 $cost（食材 $count 份）';
  }

  @override
  String cook41(int net) {
    return '淨賺 🪙 $net';
  }

  @override
  String get cook42 => '看廣告，小費 ×2';

  @override
  String cook43(int net) {
    return '收下，淨賺 🪙 $net';
  }

  @override
  String cook44(int net) {
    return '出餐！淨賺 🪙 $net';
  }

  @override
  String get cook45 => '謝謝老闆！好香～';

  @override
  String cook46(String food, String time) {
    return '等$food中… $time';
  }

  @override
  String get rename01 => '會寫在夜市街的招牌上。只能免費取名一次，之後要改得到商店買招牌重置券';

  @override
  String rename02(int count) {
    return '改好會用掉 1 張招牌重置券（持有 $count 張）';
  }

  @override
  String get rename03 => '需要招牌重置券';

  @override
  String get rename04 => '招牌已經寫好囉！想換新店名，到夜市商店買這張券就可以。';

  @override
  String get rename05 => '去商店';

  @override
  String get rename06 => '招牌重置券';

  @override
  String get rename07 => '幫攤位換一個新名字，改一次用掉一張';

  @override
  String get rename08 => '購買成功！點攤位名稱旁的鉛筆就能改名';

  @override
  String get rename09 => '幫攤位換一個新名字，改一次用掉一張。存在這支手機裡，刪除 App 後不會保留';

  @override
  String get rename10 => '招牌就這樣寫囉？';

  @override
  String get rename11 => '定下來之後，想再改名要用招牌重置券。';

  @override
  String get rename12 => '再想想';

  @override
  String get rename13 => '就叫這個';

  @override
  String get ticket01 => '遊戲券用完了';

  @override
  String get ticket02 => '先不要';

  @override
  String ticket03(int coins) {
    return '買一張 🪙 $coins';
  }

  @override
  String get ticket04 => '遊戲券';

  @override
  String ticket05(int free, int coins) {
    return '大胃王、撈金魚一局用一張\n每天送 $free 張，明天再來領\n持有 🪙 $coins';
  }

  @override
  String get ticket06 => '金幣不夠，可以看廣告換一張';

  @override
  String ticket07(int count) {
    return '看廣告換一張（今天還有 $count 次）';
  }

  @override
  String get ticket08 => '今天的廣告換券用完了';

  @override
  String ticket09(int count) {
    return '遊戲券 ×$count';
  }

  @override
  String get stallBusy => '生意熱鬧';

  @override
  String stallPopularityPerk(String mood, String group, int count) {
    return '$mood：客人一批 $group 位，一張最多點 $count 份';
  }

  @override
  String get stallSoldOutHint => '食材賣光了！翻牌翻到雞排就能補貨';

  @override
  String get stallSoldOutNext => '補貨後客人就會上門';

  @override
  String get stallSoldOutIncome => '食材賣光了，補貨後才有收入';

  @override
  String get stallSoldOutLine1 => '好想吃雞排…';

  @override
  String get stallSoldOutLine2 => '什麼時候補貨？';

  @override
  String stallPopularityHint(int floor) {
    return '做點單人氣會上升，太久沒顧攤會慢慢下降（最低 $floor%）';
  }

  @override
  String cookPopularity(int points) {
    return '人氣 +$points';
  }

  @override
  String cookStreak(int count, int percent) {
    return '生意興隆！連續 $count 張完美，小費 +$percent%';
  }

  @override
  String skinPerk(String perk, int percent) {
    String _temp0 = intl.Intl.selectLogic(
      perk,
      {
        'tour': '走透透',
        'endless': '大胃王',
        'daily': '每日挑戰',
        'goldfish': '撈金魚',
        'stall': '攤位收入',
        'stallOrder': '點餐小費',
        'pinball': '彈珠台攤',
        'claw': '夾娃娃攤',
        'other': '所有金幣',
      },
    );
    return '$_temp0 +$percent%';
  }

  @override
  String skinBonusLine(int coins) {
    return '🎴 卡背加成 +🪙 $coins';
  }

  @override
  String skinCollection(int owned, int percent) {
    return '收藏加成：擁有 $owned 款卡背，玩出來的金幣 +$percent%';
  }

  @override
  String get skinIntroTitle => '新功能：卡背加成！';

  @override
  String skinIntroBody(int cap) {
    return '裝備卡背，玩出來的金幣就有加成；收集越多款卡背，全部金幣再多加（最多 +$cap%）。';
  }

  @override
  String get skinIntroGo => '去看卡背';

  @override
  String get skinIntroLater => '知道了';

  @override
  String get skinTip => '🎴 金幣夠買卡背了！裝備卡背能多拿金幣';

  @override
  String get skinUpcoming => '🔒 即將開張';

  @override
  String skinUpcomingToast(String name) {
    return '$name攤還在準備中，開張後玩這攤達成條件就能解鎖這款卡背';
  }

  @override
  String skinStallLocked(int level) {
    return '🔒 攤車 Lv.$level';
  }

  @override
  String skinStallLockedToast(int level, String name) {
    return '攤車升到 Lv.$level 就能買$name卡背';
  }

  @override
  String get skinBonusTag => '加成';

  @override
  String skinCollectionHint(int per, int cap) {
    return '每多 1 款 +$per%，最多 +$cap%；裝備中的卡背效果另外加';
  }

  @override
  String get ticket10 => '還沒開始玩，遊戲券退給你了';

  @override
  String get ticket11 => '重新開始要再用一張遊戲券。';

  @override
  String get reminder10 => '攤位的收入';

  @override
  String get reminder11 => '攤位的收入滿了！';

  @override
  String get reminder12 => '攤位的收入等你來領，順便看看今天有沒有客人！';

  @override
  String get reminder13 => '簽到獎勵和免費轉盤等你來領！';

  @override
  String get reminder15 => '攤位的食材賣光了，收入等你來領！';

  @override
  String get reminder14 => '好久不見！回來逛夜市，簽到和免費轉盤都等著你。';

  @override
  String get streetInfoLevel => '攤車';

  @override
  String get streetInfoStock => '食材';

  @override
  String streetInfoStockValue(int count) {
    return '$count 份';
  }

  @override
  String get streetInfoBuyTicket => '點我買券';

  @override
  String get streetInfoBest => '個人紀錄';

  @override
  String streetInfoFishValue(int best) {
    return '$best 隻';
  }

  @override
  String get streetInfoNone => '還沒有';

  @override
  String get streetInfoWheelDone => '明天再來';

  @override
  String get streetInfoOpen => '點我看看';

  @override
  String streetInfoDailyReady(int count) {
    return '$count 項可以領';
  }

  @override
  String get streetInfoDailyDone => '今天都領完了';

  @override
  String streetInfoAdCoins(int coins) {
    return '看廣告領 $coins';
  }

  @override
  String streetInfoAdCoinsLeft(int count) {
    return '今天還有 $count 次';
  }

  @override
  String get streetInfoAdCoinsTap => '點我看廣告';

  @override
  String get decorSetOldTown => '古早味老攤';

  @override
  String get decorSetFortune => '招財開運';

  @override
  String get decorSetNeon => '霓虹夜店';

  @override
  String get stallOverflow => '人氣爆滿';

  @override
  String decorCardBonus(int bonus) {
    return '人氣上限 +$bonus%';
  }

  @override
  String get decorCardBonusHidden => '人氣上限 +？';

  @override
  String decorBonusNow(int cap, int bonus) {
    return '人氣上限 $cap%（裝潢 +$bonus%）';
  }

  @override
  String decorSetsHint(int found, int total) {
    return '隱藏搭配 $found/$total：同一套擺在一起，人氣上限再加！';
  }

  @override
  String get decorSetUnknown => '？？？';

  @override
  String get decorSetLocked => '尚未發現';

  @override
  String get decorSetFoundTitle => '發現隱藏搭配！';

  @override
  String decorSetFoundBody(String name, int bonus) {
    return '「$name」擺出兩件，人氣上限 +$bonus%\n三件湊齊還有更多加成！';
  }

  @override
  String get decorSetDoneTitle => '搭配湊齊！';

  @override
  String decorSetDoneBody(String name, int bonus) {
    return '「$name」三件湊齊，人氣上限一共 +$bonus%';
  }

  @override
  String get popOverflowTitle => '人氣突破 100%！';

  @override
  String popOverflowBody(int cap) {
    return '攤位爆滿，客人比以前更多！\n口味、攤車和裝潢讓人氣上限到了 $cap%';
  }

  @override
  String get popOverflowOk => '太棒了！';

  @override
  String get unlockEvents => '突發事件';

  @override
  String unlockTitle(String name) {
    return '解鎖新功能：$name！';
  }

  @override
  String get unlockGo => '去看看';

  @override
  String get unlockEventsBody =>
      '攤車變大，開始有名氣了！\n之後進攤位可能遇到網紅打卡、觀光團上門，也可能遇到警察來取締，要快點收攤！';

  @override
  String get unlockDecorBody => '有了店面就來布置吧！\n招牌、燈串、擺飾都能換，買過的裝潢還會提高人氣上限。';

  @override
  String get unlockRivalBody => '成了夜市名店，來挑戰別家攤位！\n每週和對手比賣出份數，達標就有獎勵。';

  @override
  String unlockTapTab(String name) {
    return '點這裡看看$name';
  }

  @override
  String get unlockDecorGuide => '買過的裝潢會加人氣上限；同一套擺在一起，還有隱藏的搭配加成！';

  @override
  String get unlockRivalGuide => '這週的對手在這裡：做生意賣出的份數會算進擂台，達到銅、銀、金就有獎勵。';

  @override
  String unlockLocked(int level, String name) {
    return '攤車 Lv.$level 解鎖$name';
  }

  @override
  String unlockNext(int level, String name) {
    return '下一個解鎖：Lv.$level $name';
  }

  @override
  String stallLowStock(int count, int minutes) {
    return '食材只剩 $count 份，大約 $minutes 分鐘後賣光，記得去翻牌補貨！';
  }

  @override
  String get shopDecorStall => '攤位裝潢';

  @override
  String get shopDecorNote => '招牌・燈串・擺飾';

  @override
  String get shopDecorNoStall => '先到夜市街開攤位，才能裝潢';

  @override
  String shopDecorBought(String name) {
    return '買下「$name」，已經換上攤位了！';
  }

  @override
  String shopDecorUsed(String name) {
    return '攤位換上「$name」了';
  }

  @override
  String boothFishSoon(int level, int left) {
    return '撈金魚攤準備中！走透透過到第 $level 攤就開幕，還差 $left 攤';
  }

  @override
  String get boothGoTour => '去走透透';

  @override
  String boothProgress(int done, int level) {
    return '走透透 $done/$level';
  }

  @override
  String get boothOpenBanner => '遊戲攤解鎖囉！';

  @override
  String get boothOpenTitle => '撈金魚攤開幕了！';

  @override
  String get boothOpenBody => '第一次免費撈一次，看看能撈到幾隻金魚！';

  @override
  String get boothFreePlay => '免費撈一次';

  @override
  String get boothLater => '等等再玩';

  @override
  String boothTourCountdown(int left) {
    return '再過 $left 攤，撈金魚攤就開幕！';
  }

  @override
  String get boothTourUnlocked => '🎉 撈金魚攤開幕了！回夜市街看看';

  @override
  String get boothLevelTag => '🐟 解鎖撈金魚';

  @override
  String boothLocked(int level) {
    return '🔒 走透透過第 $level 攤開放';
  }

  @override
  String rareFoodMatched(String head) {
    return '✨稀有小吃！$head';
  }

  @override
  String seasonalFoodMatched(String head) {
    return '🏮季節限定！$head';
  }

  @override
  String specialBonusLine(String food, int coins) {
    return '✨ $food加成 +🪙 $coins';
  }

  @override
  String specialBonusEndless(int percent) {
    return '✨ 吃到稀有小吃，金幣 +$percent%（已算進上面）';
  }

  @override
  String get achievementFoods30 => '夜市美食家';

  @override
  String get achievementFoods30Desc => '圖鑑收集 30 種小吃（含稀有和季節限定）';

  @override
  String get skinGourmet => '夜市美食家';

  @override
  String get foodGuideRare => '稀有';

  @override
  String get foodGuideSeasonal => '季節';

  @override
  String foodGuideRareNote(String effect) {
    return '✨ 稀有小吃：偶爾才會上桌，配到這一局金幣 +10%。\n大胃王效果：$effect';
  }

  @override
  String foodGuideSeasonNote(String from, String to) {
    return '🏮 季節限定：$from～$to 才會上桌，配到這一局金幣 +10%';
  }

  @override
  String get foodGuideLockedRare => '稀有？';

  @override
  String foodGuideLockedSeason(String from, String to) {
    return '$from～$to';
  }

  @override
  String foodMilestoneTitle(int found, int total) {
    return '收集獎勵 $found/$total';
  }

  @override
  String foodMilestoneClaimed(int coins, String item) {
    return '$coins 金幣$item已領取';
  }

  @override
  String rareEffect(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'stinky_tofu': '香味飄出來，亮出桌上一組對子',
        'oyster_vermicelli': '一碗下肚，桌上收掉 2 組',
        'pepper_bun': '吃完精神好，下一組分數 ×2',
        'wheel_cake': '順手多吃一組，照連擊加分',
        'douhua': '老闆停下來看你吃，接下來 5 翻不上菜',
        'gua_bao': '吃飽有力氣，下一次翻錯不斷連擊',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String rareEffectDone(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'stinky_tofu': '香味指路！看亮起來的那組',
        'oyster_vermicelli': '桌上收掉 2 組',
        'pepper_bun': '下一組分數 ×2',
        'wheel_cake': '順手多吃一組',
        'douhua': '老闆 5 翻不上菜',
        'gua_bao': '連擊護盾！下次翻錯不斷連擊',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String signatureHint(String food, int percent) {
    return '這攤招牌是$food，第一組就配到它金幣 +$percent%';
  }

  @override
  String signatureMatched(String head) {
    return '🏮先吃招牌！$head';
  }

  @override
  String signatureBonusLine(String food, int coins) {
    return '🏮 先吃招牌$food +🪙 $coins';
  }

  @override
  String signatureTag(String food) {
    return '招牌：$food';
  }

  @override
  String signatureGuideNote(String markets) {
    return '🏮 招牌小吃：$markets';
  }

  @override
  String fishKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'silver': '小銀魚',
        'guppy': '大肚魚',
        'pearl': '珍珠鱗',
        'lionhead': '獅子頭',
        'bubbleEye': '水泡眼',
        'turtle': '小烏龜',
        'koi': '錦鯉寶寶',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String fishKindAbout(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'silver': '小小一隻、游得很快，身體很輕，紙網不太會破，新手最好撈。',
        'guppy': '一群一群游進來，一隻很便宜，一網撈好幾隻才划算。',
        'pearl': '鱗片一顆一顆像珍珠，圓滾滾游很慢，但是很重，紙網要夠新。',
        'lionhead': '頭上長滿肉瘤像獅子的鬃毛，又胖又重，撈的時候要小心。',
        'bubbleEye': '眼睛下面掛著兩個大水泡，被嚇到會亂衝亂竄。',
        'turtle': '慢慢划水，不怕紙網的水花，可是殼很重，一不小心紙網就破了。',
        'koi': '夜市很少見的錦鯉寶寶，游得飛快，撈到就是今晚的大獎。',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String fishStallProgress(int level, int left) {
    return '攤位 Lv.$level・再撈 $left 隻升級';
  }

  @override
  String fishStallMax(int level) {
    return '攤位 Lv.$level（最高級）';
  }

  @override
  String fishStallLevelUp(int level, String fish) {
    return '🎉 撈金魚攤升到 Lv.$level！開始出現$fish';
  }

  @override
  String fishGuideLocked(int level) {
    return '攤位 Lv.$level 出現';
  }

  @override
  String get achievementFish7 => '撈魚好手';

  @override
  String get achievementFish7Desc => '圖鑑收集 7 種魚';

  @override
  String get achievementFishAll => '撈魚達人';

  @override
  String get achievementFishAllDesc => '圖鑑收集全部 11 種魚';

  @override
  String get skinFishMaster => '撈魚達人';

  @override
  String starsInfoTitle(int stars, int max) {
    return '⭐ 星星 $stars / $max';
  }

  @override
  String get starsInfoHow => '時間剩越多，星星越多';

  @override
  String get starsInfoOk => '知道了';

  @override
  String get howToMore => '看詳細規則 ▾';

  @override
  String get howToLess => '收起來 ▴';

  @override
  String howToPic(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'remember': '先記住位置',
        'same': '一樣就配對',
        'different': '不一樣蓋回去',
        'time_stars': '時間剩越多，星星越多',
        'stars_coins': '星越多\n金幣越多',
        'next_stall': '過關開\n下一攤',
        'signature': '先吃招牌\n金幣 +20%',
        'table_full': '桌子塞滿\n就收攤',
        'fever': '連配 5 組\n分數加倍',
        'all_clear': '全部吃光\n加分',
        'revive': '喝酸梅湯\n再吃一輪',
        'fish_scoop': '魚游進網\n再撈',
        'fish_tear': '亂動紙會破',
        'fish_rare': '越稀有\n越值錢',
        'ad_peek': '偷看全部牌',
        'ad_time': '多一點時間',
        'ad_double': '金幣加倍',
        'daily': '每日任務',
        'wheel': '轉盤',
        'challenge': '每日挑戰',
        'achievements': '成就',
        'guide': '圖鑑',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String fishStallInfoTitle(int level) {
    return '🐟 撈金魚攤 Lv.$level';
  }

  @override
  String fishStallInfoCount(int total, int next) {
    return '累計撈到 $total / $next 隻';
  }

  @override
  String fishStallInfoMax(int total) {
    return '累計撈到 $total 隻・已經最高級';
  }

  @override
  String get fishStallInfoHow => '撈越多魚，攤位升級，水盆出現新的魚';

  @override
  String fishStallInfoNeed(int count) {
    return '$count 隻';
  }

  @override
  String seasonTitle(int month, String theme) {
    return '$month 月$theme賽季';
  }

  @override
  String seasonTheme(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'y2026m12': '暖身',
        'y2027m01': '新春',
        'y2027m02': '元宵',
        'other': '大胃王',
      },
    );
    return '$_temp0';
  }

  @override
  String seasonRewardTickets(int count) {
    return '遊戲券 ×$count';
  }

  @override
  String seasonRewardItems(int count) {
    return '放大鏡、護身符各 ×$count';
  }

  @override
  String seasonRewardDecor(String name) {
    return '限定燈串「$name」';
  }

  @override
  String get seasonRewardSkin => '限定卡背';

  @override
  String seasonEndsIn(int days, int hours) {
    return '還剩 $days 天 $hours 小時';
  }

  @override
  String seasonEndsInHours(int hours) {
    return '最後 $hours 小時！';
  }

  @override
  String seasonBest(int score) {
    return '本季最高 $score 分';
  }

  @override
  String get seasonHow => '大胃王一局拿到門檻分數就送獎勵，每月 1 號重新開始';

  @override
  String seasonTierScore(int man) {
    return '$man 萬';
  }

  @override
  String seasonNext(int need, String reward) {
    return '再 $need 分拿$reward';
  }

  @override
  String get seasonAllDone => '本季獎勵全部拿到了！';

  @override
  String seasonGot(String reward) {
    return '🎉 賽季獎勵：$reward';
  }

  @override
  String seasonResult(String best, String next) {
    return '🏆 $best・$next';
  }

  @override
  String get seasonPill => '賽季';

  @override
  String seasonIntroTitle(String title) {
    return '🎉 $title開始！';
  }

  @override
  String get seasonOk => '知道了';

  @override
  String seasonLimited(int month) {
    return '$month 月賽季限定';
  }

  @override
  String seasonSkinHow(String title, int man) {
    return '$title：大胃王一局 $man 萬分就能拿到';
  }

  @override
  String seasonSkinOver(String title) {
    return '這款是$title限定，已經結束了';
  }

  @override
  String get decorLightsNewYear => '新春燈籠';

  @override
  String get skinSeason202701 => '新春開運';

  @override
  String get skinSeason202701Mark => '福';

  @override
  String get skinSeason202702 => '元宵花燈';

  @override
  String get skinSeason202702Mark => '圓';

  @override
  String get decorLightsLanternFestival => '元宵花燈';

  @override
  String seasonBoardRank(int rank, int total) {
    return '你是第 $rank 名・共 $total 人';
  }

  @override
  String get seasonBoardNotYet => '還沒上榜，玩一局大胃王就上榜';

  @override
  String get seasonBoardList => '本季排行';

  @override
  String get seasonBoardOffline => '連不上排行榜，等一下再試';

  @override
  String get seasonBoardRetry => '再試一次';

  @override
  String get seasonBoardPlay => '去吃大胃王衝名次';

  @override
  String get seasonBoardGlobal => '全球歷史紀錄';

  @override
  String get seasonBoardHint => '長按名字可以檢舉，或不再顯示這個人的名稱';

  @override
  String get seasonBoardReport => '檢舉這個名稱';

  @override
  String get seasonBoardHide => '不要再顯示這個人的名稱';

  @override
  String get seasonBoardReported => '已檢舉，我們會盡快處理';

  @override
  String get seasonBoardReportFailed => '檢舉沒送出去，等一下再試';

  @override
  String get seasonBoardHidden => '之後這個人只會顯示替代名稱';

  @override
  String get seasonBoardYou => '你';

  @override
  String get seasonBoardEmpty => '還沒有人上榜，搶第一個！';

  @override
  String get seasonBoardRewards => '名次獎勵（賽季結束後發）';

  @override
  String get seasonBoardOpen => '看排行榜';

  @override
  String get settingsSeasonPublic => '攤位名稱可以出現在排行榜';

  @override
  String get settingsSeasonPublicSub => '關掉的話，賽季排行榜上顯示替代名稱';

  @override
  String get stallNameNotAllowed => '這個名字不能用喔，換一個吧';

  @override
  String get seasonRankTier1 => '第 1 名';

  @override
  String get seasonRankTier2 => '第 2～3 名';

  @override
  String get seasonRankTier3 => '前 10%';

  @override
  String get seasonRankTier4 => '前 50%';

  @override
  String get seasonRankTier5 => '有上榜';

  @override
  String get seasonRankBody1 => '金獎盃・皇冠\n名字掛夜市入口\n名店 30 天\n無限暢玩 7 天\n招財貓 ×3';

  @override
  String get seasonRankBody2 => '銀／銅獎盃\n名店 14 天\n無限暢玩 3 天\n招財貓 ×2';

  @override
  String get seasonRankBody3 => '限定紅燈籠\n名店 7 天\n無限暢玩 1 天\n招財貓 ×1';

  @override
  String get seasonRankBody4 => '遊戲券 ×10\n放大鏡 ×2\n護身符 ×2';

  @override
  String get seasonRankBody5 => '遊戲券 ×5\n金幣 500';

  @override
  String get seasonBoardSwipe => '左右滑動看全部獎勵';

  @override
  String seasonBannerRank(String title, int rank) {
    return '$title・你是第 $rank 名';
  }

  @override
  String seasonBannerOpen(String title) {
    return '$title・看排行榜';
  }

  @override
  String seasonPillRank(int rank) {
    return '第 $rank 名';
  }

  @override
  String seasonResultRank(int rank) {
    return '🏆 本季排行第 $rank 名';
  }

  @override
  String seasonResultRankUp(int rank, int up) {
    return '🏆 本季排行第 $rank 名（▲$up）';
  }

  @override
  String get streetChampion => '冠軍攤位';

  @override
  String get streetChampionShort => '冠軍';

  @override
  String get streetChampionVacant => '虛位以待';

  @override
  String streetChampionPlate(int month) {
    return '$month 月冠軍';
  }

  @override
  String get streetChampionEmpty => '每個月大胃王賽季的第 1 名，下個月攤位會整間擺在這裡，大家的夜市街都看得到！';

  @override
  String get streetChampionBoard => '🏆 看本季排行榜，我也要上榜';

  @override
  String get streetChampionScore => '冠軍成績';

  @override
  String streetChampionScoreValue(int score, int level) {
    return '$score 分・攤位 Lv.$level';
  }

  @override
  String get streetChampionNote => '冠軍升級、換裝潢，這裡也會跟著變。';

  @override
  String streetGateChampion(int month) {
    return '$month 月大胃王冠軍';
  }

  @override
  String streetGateScore(int score) {
    return '$score 分';
  }

  @override
  String streetGateBoard(int month) {
    return '點布條看 $month 月完整榜單';
  }

  @override
  String get seasonEnded => '這季已經結束';

  @override
  String streetGateLeader(int month) {
    return '$month 月目前領先';
  }

  @override
  String get streetGateBoardNow => '點布條看本季排行榜';

  @override
  String get streetLeaderScore => '目前成績';

  @override
  String get streetLeaderNote => '賽季還沒結束，誰拿第一名，這間攤位就換成誰的！';

  @override
  String get boothNameBalloons => '射氣球攤';

  @override
  String get boothNameRings => '套圈圈攤';

  @override
  String get boothNamePinball => '彈珠台';

  @override
  String boothSoonTour(String name, int level, int left) {
    return '$name準備中！走透透過到第 $level 攤就開幕，還差 $left 攤';
  }

  @override
  String boothSoonFish(String name, int level, int now) {
    return '$name準備中！撈金魚攤升到 Lv$level 就開幕（現在 Lv$now）';
  }

  @override
  String boothSoonStall(String name, int level, int now) {
    return '$name準備中！你的攤位升到 Lv$level 就開幕（現在 Lv$now）';
  }

  @override
  String boothProgressFish(int now, int level) {
    return '撈金魚 Lv$now/$level';
  }

  @override
  String boothProgressStall(int now, int level) {
    return '攤位 Lv$now/$level';
  }

  @override
  String get boothGoFish => '去撈金魚';

  @override
  String get boothGoStall => '去升級攤位';

  @override
  String boothOpenTitleNamed(String name) {
    return '$name開幕了！';
  }

  @override
  String get boothOpenBodyBalloons => '第一次免費射一次，看看能射破幾顆氣球！';

  @override
  String get boothOpenBodyRings => '第一次免費套一次，看看能套中什麼獎品！';

  @override
  String get boothOpenBodyPinball => '第一次免費玩一次，看看彈珠會掉進哪一格！';

  @override
  String get boothFreePlayAny => '免費玩一次';

  @override
  String boothTourCountdownNamed(int left, String name) {
    return '再過 $left 攤，$name就開幕！';
  }

  @override
  String boothUnlockedNamed(String name) {
    return '🎉 $name開幕了！回夜市街看看';
  }

  @override
  String get boothLevelTagBalloons => '🎈 解鎖射氣球';

  @override
  String boothBestLine(int best) {
    return '個人紀錄：🪙 $best';
  }

  @override
  String boothBestValue(int best) {
    return '🪙 $best';
  }

  @override
  String get boothSoonName => '即將開張';

  @override
  String get boothSoonShort => '？？';

  @override
  String get balloon01 => '點氣球射飛鏢';

  @override
  String get balloon02 => '氣球會飄，要射在前面一點，越射越快';

  @override
  String get balloon03 => '連中 3 支以上，每支多 🪙2';

  @override
  String balloonLegendGold(int coins) {
    return '+🪙$coins\n會飛走';
  }

  @override
  String get balloonLegendStar => '多一支\n飛鏢';

  @override
  String balloonLegendFreeze(int seconds) {
    return '牆停住\n$seconds 秒';
  }

  @override
  String get balloonLegendFirework => '左右\n一起炸';

  @override
  String balloonLegendDouble(int count) {
    return '$count 支飛鏢\n🪙×2';
  }

  @override
  String get balloonLegendMagnet => '下一支\n必中';

  @override
  String balloonLegendBig(int coins) {
    return '射兩下\n+🪙$coins';
  }

  @override
  String balloonLegendMini(int coins) {
    return '很小顆\n+🪙$coins';
  }

  @override
  String balloonLegendChameleon(int coins) {
    return '變金色時\n+🪙$coins';
  }

  @override
  String get balloonLegendInk => '別射！\n擋視線';

  @override
  String balloonLegendBomb(int coins) {
    return '別射！\n-🪙$coins';
  }

  @override
  String balloonFrozen(int seconds) {
    return '冰凍！牆停 $seconds 秒';
  }

  @override
  String get balloonFirework => '煙火！';

  @override
  String balloonDouble(int count) {
    return '接下來 $count 支 🪙×2！';
  }

  @override
  String get balloonMagnet => '下一支必中！';

  @override
  String get balloonCrack => '再一下！';

  @override
  String get balloonInk => '墨汁！';

  @override
  String balloonDoubleLeft(int count) {
    return '🪙×2 剩 $count 支';
  }

  @override
  String get boothTapToStart => '👆 點一下開始';

  @override
  String get balloonItemDarts => '加購飛鏢';

  @override
  String balloonItemDartsDesc(int count) {
    return '這局多 $count 支飛鏢';
  }

  @override
  String get balloonItemScope => '準星';

  @override
  String get balloonItemScopeDesc => '這局命中範圍變大，飛鏢飛的時候顯示落點';

  @override
  String balloonItemDartsUsed(int count) {
    return '🎯 多 $count 支飛鏢！';
  }

  @override
  String get balloonItemScopeUsed => '🔭 準星上膛！';

  @override
  String get balloonGearLight => '輕量飛鏢';

  @override
  String balloonGearLightEffect(int percent) {
    return '飛鏢飛快 $percent%，比較好預判';
  }

  @override
  String get balloonGearBag => '鏢袋';

  @override
  String balloonGearBagEffect(int count) {
    return '每局多 $count 支飛鏢';
  }

  @override
  String get dartSkinClassic => '經典紅鏢';

  @override
  String get dartSkinBamboo => '竹筷飛鏢';

  @override
  String get dartSkinRainbow => '彩虹羽毛';

  @override
  String get dartSkinFlame => '火焰飛鏢';

  @override
  String dartSkinPerk(int percent) {
    return '射氣球金幣 +$percent%';
  }

  @override
  String get dartSkinNoPerk => '基本款，沒有加成';

  @override
  String get dartSkinTab => '造型';

  @override
  String dartSkinBonusLine(int coins) {
    return '🎯 飛鏢加成 +🪙 $coins';
  }

  @override
  String get ringItemExtra => '加購圈圈';

  @override
  String ringItemExtraDesc(int count) {
    return '這局多 $count 個圈圈';
  }

  @override
  String get ringItemBig => '大圈圈';

  @override
  String get ringItemBigDesc => '這局圈圈變大，比較容易套中';

  @override
  String ringItemExtraUsed(int count) {
    return '⭕ 多 $count 個圈圈！';
  }

  @override
  String get ringItemBigUsed => '🛟 大圈圈上場！';

  @override
  String get ringGearSteady => '穩手護腕';

  @override
  String ringGearSteadyEffect(int percent) {
    return '丟出去的亂偏少 $percent%';
  }

  @override
  String get ringGearBag => '圈圈袋';

  @override
  String ringGearBagEffect(int count) {
    return '每局多 $count 個圈圈';
  }

  @override
  String get ringSkinClassic => '彩色圈圈';

  @override
  String get ringSkinBamboo => '竹編圈圈';

  @override
  String get ringSkinGold => '金圈圈';

  @override
  String get ringSkinNeon => '霓虹圈圈';

  @override
  String ringSkinPerk(int percent) {
    return '套圈圈金幣 +$percent%';
  }

  @override
  String ringSkinBonusLine(int coins) {
    return '⭕ 圈圈加成 +🪙 $coins';
  }

  @override
  String get shopRingStall => '套圈圈攤';

  @override
  String get shopRingNote => '加購圈圈・大圈圈・圈圈袋・圈圈造型';

  @override
  String get pinItemExtra => '加購彈珠';

  @override
  String pinItemExtraDesc(int count) {
    return '這局多 $count 顆彈珠';
  }

  @override
  String get pinItemBig => '大洞口';

  @override
  String get pinItemBigDesc => '這局台面上的洞變大，比較容易進';

  @override
  String pinItemExtraUsed(int count) {
    return '🔮 多 $count 顆彈珠！';
  }

  @override
  String get pinItemBigUsed => '🕳️ 洞口變大了！';

  @override
  String get pinGearMagnet => '磁鐵洞口';

  @override
  String pinGearMagnetEffect(int percent) {
    return '台面上的洞大 $percent%';
  }

  @override
  String get pinGearBag => '彈珠袋';

  @override
  String pinGearBagEffect(int count) {
    return '每局多 $count 顆彈珠';
  }

  @override
  String get marbleSkinGlass => '玻璃彈珠';

  @override
  String get marbleSkinSwirl => '彩紋彈珠';

  @override
  String get marbleSkinGold => '金彈珠';

  @override
  String get marbleSkinRainbow => '彩虹彈珠';

  @override
  String marbleSkinPerk(int percent) {
    return '彈珠台金幣 +$percent%';
  }

  @override
  String marbleSkinBonusLine(int coins) {
    return '🔮 彈珠加成 +🪙 $coins';
  }

  @override
  String get shopPinballStall => '彈珠台攤';

  @override
  String get shopPinballNote => '加購彈珠・大洞口・彈珠袋・彈珠造型';

  @override
  String get shopBalloonStall => '射氣球攤';

  @override
  String get shopBalloonNote => '加購飛鏢・準星・鏢袋・飛鏢造型';

  @override
  String get balloonDarts => '飛鏢';

  @override
  String balloonHit(int coins) {
    return '+🪙$coins';
  }

  @override
  String balloonCombo(int count, int coins) {
    return '$count 連中！+🪙$coins';
  }

  @override
  String get balloonExtraDart => '⭐ 多一支飛鏢！';

  @override
  String balloonBomb(int coins) {
    return '黑氣球！-🪙$coins';
  }

  @override
  String get balloonBombNoCoins => '黑氣球！連中歸零';

  @override
  String get balloonFaster => '加速！';

  @override
  String get balloonMiss => '沒射中';

  @override
  String get balloonDone => '收工囉！';

  @override
  String get balloonNone => '一顆都沒射破';

  @override
  String balloonSummary(int hits, int coins) {
    return '射破 $hits 顆，🪙 $coins';
  }

  @override
  String get balloonNoneTip => '瞄準氣球正中間，會飄的要射在前面一點';

  @override
  String balloonAgain(int coins) {
    return '領 🪙 $coins，再射一次';
  }

  @override
  String get balloonAgainPlain => '再射一次';

  @override
  String get balloonStart => '開始射氣球';

  @override
  String get balloonIntro => '拿飛鏢射氣球換金幣！一局 10 支飛鏢、30 秒';

  @override
  String get ring01 => '往上滑，把圈圈丟出去';

  @override
  String get ring02 => '滑越快丟越遠，往左右斜就往左右偏';

  @override
  String get ring03 => '越後排的獎品越值錢，也越難套中';

  @override
  String get ringRings => '圈圈';

  @override
  String ringWon(int coins) {
    return '套中了！+🪙$coins';
  }

  @override
  String get ringMiss => '沒套中';

  @override
  String get ringDone => '收攤囉！';

  @override
  String get ringNone => '一個都沒套中';

  @override
  String ringSummary(int count, int coins) {
    return '套中 $count 個，🪙 $coins';
  }

  @override
  String get ringNoneTip => '圈圈要落在獎品正上方才算套中';

  @override
  String ringAgain(int coins) {
    return '領 🪙 $coins，再套一次';
  }

  @override
  String get ringAgainPlain => '再套一次';

  @override
  String get ringStart => '開始套圈圈';

  @override
  String get ringIntro => '丟圈圈套獎品換金幣！一局 5 個圈圈';

  @override
  String get pin01 => '往下拉發射桿，放開就把彈珠射出去';

  @override
  String get pin02 => '拉越多射越大力，不用等前一顆，可以連續發射';

  @override
  String get pin03 => '掉進洞裡分數最高，底下越中間的格子越多分';

  @override
  String get pinBalls => '彈珠';

  @override
  String get pinPull => '往下拉';

  @override
  String pinPoints(int points) {
    return '+$points 分';
  }

  @override
  String pinPocket(int points) {
    return '進洞！+$points 分';
  }

  @override
  String get pinReturned => '力氣不夠，彈珠還你';

  @override
  String get pinDone => '打完囉！';

  @override
  String pinSummary(int points) {
    return '總共 $points 分，🪙 $points';
  }

  @override
  String pinAgain(int coins) {
    return '領 🪙 $coins，再玩一次';
  }

  @override
  String get pinAgainPlain => '再玩一次';

  @override
  String get pinStart => '開始打彈珠';

  @override
  String get pinIntro => '打彈珠拿分數換金幣！一局 10 顆彈珠';

  @override
  String get pinScore => '分數';

  @override
  String get streetLineBalloons1 => '啪！射破了！';

  @override
  String get streetLineBalloons2 => '金色氣球在那邊！';

  @override
  String get streetLineBalloons3 => '連射三顆！';

  @override
  String get streetLineBalloons4 => '炸彈氣球別碰！';

  @override
  String get streetLineBalloons5 => '冰凍氣球好好用';

  @override
  String get streetLinePinball3 => '30 分洞進了！';

  @override
  String get streetLinePinball4 => '拉滿就往左邊跑';

  @override
  String get streetLinePinball5 => '9 分格拜託拜託…';

  @override
  String get streetLineRings1 => '套中了！';

  @override
  String get streetLineRings2 => '熊熊娃娃我要！';

  @override
  String get streetLineRings3 => '再往左一點…';

  @override
  String get streetLineRings4 => '最後一圈了！';

  @override
  String get streetLineRings5 => '彈珠汽水套到了！';

  @override
  String get streetLineChampion1 => '這就是冠軍的攤位！';

  @override
  String get streetLineChampion2 => '下一季換我上去！';

  @override
  String get streetLineChampion3 => '冠軍的雞排一定特別好吃';

  @override
  String get streetLineChampion4 => '好想跟冠軍合照～';

  @override
  String get streetLineChampion5 => '冠軍也是從小攤開始的吧';

  @override
  String get streetLineChampionNone1 => '冠軍攤位還空著耶';

  @override
  String get streetLineChampionNone2 => '虛位以待…誰會是冠軍？';

  @override
  String get streetLineChampionNone3 => '這季我要拚第一！';

  @override
  String get streetLineChampionNone4 => '大胃王排行榜衝起來！';

  @override
  String get streetLineChampionNone5 => '冠軍會擺什麼攤呢？';

  @override
  String get streetLinePinball1 => '進洞了！';

  @override
  String get streetLinePinball2 => '再一顆就好…';

  @override
  String get fishItemFeed => '魚飼料';

  @override
  String get fishItemFeedDesc => '撒在第一次下網的地方，魚會游過來 6 秒，也不怕紙網';

  @override
  String get fishItemFeedUsed => '撒飼料囉！魚游過來了';

  @override
  String get fishItemPatch => '補網膠帶';

  @override
  String get fishItemPatchDesc => '這一局紙網第一次要破時，自動補回一半';

  @override
  String get fishItemPatchUsed => '貼好膠帶，紙網破一次也不怕';

  @override
  String get fishItemPatchDone => '🩹 膠帶補好了！';

  @override
  String get fishItemNoBoard => '用了道具，這局不列入排行榜';

  @override
  String get fishItemNone => '這局沒用道具';

  @override
  String fishFeedLeft(int seconds) {
    return '魚飼料還剩 $seconds 秒';
  }

  @override
  String get fishFeedDone => '魚飼料吃完了';

  @override
  String get fishPatchReady => '補網膠帶待命中';

  @override
  String get fishPatchUsed => '膠帶補過了';

  @override
  String get fishItemShortSpare => '備用網';

  @override
  String get streetShop => '商店';

  @override
  String get fishItemLucky => '招財燈';

  @override
  String get fishItemLuckyDesc => '這一局稀有魚出現的機會加倍';

  @override
  String get fishItemLuckyUsed => '招財燈亮了！稀有魚變多';

  @override
  String get fishGearCalm => '輕巧網框';

  @override
  String fishGearCalmEffect(int percent) {
    return '嚇到魚的範圍小 $percent%';
  }

  @override
  String get fishGearBig => '大網框';

  @override
  String fishGearBigEffect(int percent) {
    return '紙網大 $percent%';
  }

  @override
  String get fishGearWaterproof => '防水紙';

  @override
  String fishGearWaterproofEffect(int percent) {
    return '紙網耗損少 $percent%';
  }

  @override
  String get netSkinClassic => '經典藍框';

  @override
  String get netSkinBamboo => '竹編網框';

  @override
  String get netSkinGold => '金框';

  @override
  String get netSkinKoi => '錦鯉框';

  @override
  String netSkinPerk(int percent) {
    return '撈金魚金幣 +$percent%';
  }

  @override
  String get netSkinNoPerk => '基本款，沒有加成';

  @override
  String get netSkinTab => '網框';

  @override
  String netSkinBonusLine(int coins) {
    return '🥅 網框加成 +🪙 $coins';
  }

  @override
  String get boothLeaveTitle => '確定要返回夜市街嗎？';

  @override
  String get boothLeaveScored => '這局會直接結算，剩下的就不能玩了。';

  @override
  String get boothLeaveEmpty => '這局還沒拿到金幣，遊戲券不會退回。';

  @override
  String get boothLeaveConfirm => '返回夜市街';
}
