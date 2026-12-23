-- Pukgo: add translation columns for communities (run once in Supabase > SQL Editor)
alter table communities add column if not exists name_zh text;
alter table communities add column if not exists description_en text;
alter table communities add column if not exists description_zh text;

-- ชุมชนบ้านไม้ขาว
update communities set
  name_en = 'Ban Mai Khao Community',
  name_zh = '迈考村社区',
  description_en = 'Phuket''s longest beach and a nesting ground for sea turtles, with a conservation centre and baby-turtle release activities.',
  description_zh = '普吉最长的海滩，也是海龟产卵地，设有保育中心，可参与放生小海龟回归大海的活动。'
where name_th like '%ไม้ขาว%';

-- ชุมชนราไวย์
update communities set
  name_en = 'Rawai Community',
  name_zh = '拉威社区',
  description_en = 'An Urak Lawoi sea-gypsy community that has lived by the Andaman Sea for over 300 years, with a beachside fresh-fish market, longtail boats to nearby islands and a traditional boat-floating ceremony.',
  description_zh = '在安达曼海边生活了三百多年的乌拉克拉沃海上吉普赛社区，有海边鲜鱼市场、前往附近岛屿的长尾船，以及世代相传的放船仪式。'
where name_th like '%ราไวย์%';

-- ชุมชนกะทู้
update communities set
  name_en = 'Kathu Community',
  name_zh = '卡图社区',
  description_en = 'Birthplace of Phuket''s tin-mining town, home to a mining museum, the Kathu Shrine where the Vegetarian Festival began, and traditional Hokkien food.',
  description_zh = '普吉锡矿小镇的发源地，有锡矿博物馆、素食节起源地卡图神庙，以及传统福建美食。'
where name_th like '%กะทู้%';

-- ชุมชนย่านเมืองเก่าภูเก็ต
update communities set
  name_en = 'Phuket Old Town Community',
  name_zh = '普吉老城区社区',
  description_en = 'A district of century-old Sino-Portuguese shophouses with long-standing coffee shops, street art and local Phuket food to try.',
  description_zh = '拥有百年历史的中葡式建筑街区，有老字号咖啡馆、街头艺术和地道的普吉美食。'
where name_th like '%เมืองเก่า%';

-- ชุมชนบางโรง / ป่าคลอก (อ.ถลาง)
update communities set
  name_en = coalesce(nullif(name_en, name_th), 'Bang Rong Community'),
  name_zh = '邦隆社区',
  description_en = 'A Muslim community beside the mangrove forest with a traditional fishing way of life: boat trips through the mangroves, feeding macaques and fresh seafood straight from the boats.',
  description_zh = '红树林旁的穆斯林渔村，保留传统渔业生活，可乘船游览红树林、喂食猕猴，品尝渔船直送的新鲜海鲜。'
where name_th like '%บางโรง%' or name_th like '%ป่าคลอก%';

-- check the result
select name_th, name_en, name_zh, left(description_en, 40) as en, left(description_zh, 20) as zh from communities;
