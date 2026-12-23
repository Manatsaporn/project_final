-- Pukgo: activity translations (run once in Supabase > SQL Editor)
alter table activities add column if not exists name_en text;
alter table activities add column if not exists name_zh text;
alter table activities add column if not exists note_en text;
alter table activities add column if not exists note_zh text;

update activities set name_en = 'Bang Rong Pier', name_zh = '邦隆码头', note_en = 'Boarding point · free entry', note_zh = '乘船点 · 免门票' where name = 'ท่าเรือบางโรง';
update activities set name_en = 'Ban Bang Rong Mangrove Forest', name_zh = '邦隆村红树林', note_en = '800 m nature trail', note_zh = '800 米自然步道' where name = 'ป่าชายเลนบ้านบางโรง';
update activities set name_en = 'Mangrove Boat Trip', name_zh = '红树林乘船游', note_en = '2 hours · local guide included', note_zh = '2 小时 · 含当地导游' where name = 'ล่องเรือป่าโกงกาง';
update activities set name_en = 'Kayaking to See Macaques', name_zh = '划皮划艇看猕猴', note_en = '1.5 hours · family friendly', note_zh = '1.5 小时 · 适合家庭' where name = 'พายคายัคชมลิงแสม';
update activities set name_en = 'Seaside Homestay', name_zh = '海边民宿', note_en = 'Sleeps 2 · breakfast included', note_zh = '可住 2 人 · 含早餐' where name = 'โฮมสเตย์บ้านริมเล';
update activities set name_en = 'Seafood Lunch', name_zh = '海鲜午餐', note_en = 'Local dishes · sour fish soup with sea bass', note_zh = '当地菜 · 酸鲈鱼汤' where name = 'มื้อกลางวันอาหารทะเล';
update activities set name_en = 'Thalang Road', name_zh = '他朗路', note_en = 'Main street of the Old Town', note_zh = '老城区主街' where name = 'ถนนถลาง';
update activities set name_en = 'Thai Hua Museum', name_zh = '泰华博物馆', note_en = 'Open 09:00–17:00 · closed Mondays', note_zh = '09:00–17:00 开放 · 周一闭馆' where name = 'พิพิธภัณฑ์ไทยหัว';
update activities set name_en = 'Sino-Portuguese Architecture Walk', name_zh = '中葡建筑徒步游', note_en = '2 hours · guide tells the story of each building', note_zh = '2 小时 · 导游讲解每栋建筑的历史' where name = 'เดินชมตึกชิโน-โปรตุกีส';
update activities set name_en = 'Batik Workshop', name_zh = '蜡染工作坊', note_en = '1.5 hours · take your fabric home', note_zh = '1.5 小时 · 作品可带回家' where name = 'เวิร์กช็อปผ้าบาติก';
update activities set name_en = 'Old Shophouse Guesthouse', name_zh = '老宅旅馆', note_en = 'Sleeps 2 · in the heart of Dibuk Road', note_zh = '可住 2 人 · 位于迪布路中心' where name = 'เกสต์เฮาส์ตึกเก่า';
update activities set name_en = 'Hokkien Food Tasting Tour', name_zh = '福建美食品尝之旅', note_en = '5 shops · Hokkien noodles, O-tao', note_zh = '品尝 5 家店 · 福建面、蚝煎' where name = 'ทัวร์ชิมอาหารฮกเกี้ยน';
update activities set name_en = 'Mai Khao Beach', name_zh = '迈考海滩', note_en = '9 km long beach · sunset views', note_zh = '9 公里长滩 · 观赏日落' where name = 'หาดไม้ขาว';
update activities set name_en = 'Sea Turtle Conservation Centre', name_zh = '海龟保育中心', note_en = 'Open 08:30–16:30 daily', note_zh = '每天 08:30–16:30 开放' where name = 'ศูนย์อนุรักษ์เต่าทะเล';
update activities set name_en = 'Beach Forest Planting', name_zh = '海滩植树', note_en = '2 hours · 3 seedlings per person', note_zh = '2 小时 · 每人 3 棵树苗' where name = 'ปลูกป่าชายหาด';
update activities set name_en = 'Morning Turtle Track Walk', name_zh = '清晨寻找海龟足迹', note_en = '05:30–07:00 · during nesting season', note_zh = '05:30–07:00 · 产卵季节' where name = 'เดินสำรวจรอยเต่าตอนเช้า';
update activities set name_en = 'Beachfront House', name_zh = '海滨小屋', note_en = 'Sleeps 4 · kitchen available', note_zh = '可住 4 人 · 可使用厨房' where name = 'บ้านพักติดหาด';
update activities set name_en = 'Beach BBQ Dinner', name_zh = '海滩烧烤晚餐', note_en = 'Grilled seafood · tables on the sand', note_zh = '烤海鲜 · 沙滩上用餐' where name = 'มื้อเย็นบาร์บีคิวริมหาด';
update activities set name_en = 'Rawai Beach', name_zh = '拉威海滩', note_en = 'Longtail boat viewpoint · free entry', note_zh = '观赏长尾船 · 免门票' where name = 'หาดราไวย์';
update activities set name_en = 'Urak Lawoi Sea Gypsy Village', name_zh = '乌拉克拉沃海上吉普赛村', note_en = 'Learn the sea-gypsy way of life · guided by locals', note_zh = '了解海上吉普赛人的生活 · 社区导游带领' where name = 'หมู่บ้านชาวเลอูรักลาโว้ย';
update activities set name_en = 'Longtail Boat to Coral Island', name_zh = '乘长尾船去珊瑚岛', note_en = 'Half day · life jackets and snorkel gear included', note_zh = '半天 · 含救生衣和浮潜装备' where name = 'นั่งเรือหางยาวไปเกาะเฮ';
update activities set name_en = 'Screw-Pine Weaving Class', name_zh = '露兜叶编织课', note_en = '1.5 hours · take home a souvenir', note_zh = '1.5 小时 · 可带回纪念品' where name = 'เรียนสานใบเตยทะเล';
update activities set name_en = 'Rawai Beach House', name_zh = '拉威海边小屋', note_en = 'Sleeps 2 · walk to the fish market', note_zh = '可住 2 人 · 步行可到鱼市' where name = 'บ้านพักริมหาดราไวย์';
update activities set name_en = 'Pick & Cook Seafood at the Fish Market', name_zh = '鱼市选购海鲜现场烹饪', note_en = 'Cooked by locals · priced by weight', note_zh = '当地人代为烹饪 · 按重量计价' where name = 'เลือกซื้อและปรุงอาหารทะเลที่ตลาดปลา';
update activities set name_en = 'Phuket Mining Museum', name_zh = '普吉矿业博物馆', note_en = 'Open 09:00–16:00 · closed Mondays', note_zh = '09:00–16:00 开放 · 周一闭馆' where name = 'พิพิธภัณฑ์เหมืองแร่ภูเก็ต';
update activities set name_en = 'Kathu Shrine', name_zh = '卡图神庙', note_en = 'Where the Vegetarian Festival began · free entry', note_zh = '素食节发源地 · 免门票' where name = 'ศาลเจ้ากะทู้';
update activities set name_en = 'Mining Town Walk with a Local Guide', name_zh = '与社区导游漫步矿业小镇', note_en = '2 hours · stories from miners'' descendants', note_zh = '2 小时 · 聆听矿工后代讲故事' where name = 'เดินชมเมืองเหมืองแร่กับไกด์ชุมชน';
update activities set name_en = 'Hokkien Dessert Workshop', name_zh = '福建传统糕点工作坊', note_en = '2 hours · make Ang Ku and O-aew', note_zh = '2 小时 · 制作红龟粿和爱玉冰' where name = 'เวิร์กช็อปทำขนมพื้นเมืองฮกเกี้ยน';
update activities set name_en = 'Kathu Old House Guesthouse', name_zh = '卡图老宅旅馆', note_en = 'Sleeps 2 · building over 80 years old', note_zh = '可住 2 人 · 80 多年历史的老楼' where name = 'เกสต์เฮาส์ตึกเก่ากะทู้';
update activities set name_en = 'Community-Style Hokkien Lunch', name_zh = '社区风味福建午餐', note_en = 'Hokkien noodles · Mu Hong · O-aew', note_zh = '福建面 · 卤肉 · 爱玉冰' where name = 'มื้อเที่ยงอาหารฮกเกี้ยนสูตรชุมชน';

-- activities that still have no translation (translate these by hand)
select name, note from activities where name_en is null;
