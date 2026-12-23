# Pukgo — เที่ยวชุมชนภูเก็ต (Flutter)
โค้ด Flutter ที่แปลงจากไฟล์ออกแบบ Figma "UI Project phuket tour" ครบทั้ง 10 หน้า
พร้อมส่วนที่เพิ่มเข้ามา คือ **หน้าจองกิจกรรมที่มีดรอปดาวน์เลือกวันจอง** และ **หน้ารีวิวความพึงพอใจ**

## วิธีรัน

```bash
flutter create --project-name pukgo .   # ถ้ายังไม่มีโฟลเดอร์ android/ios
flutter pub get
flutter run
```

> ถ้ารันแล้ว error เรื่องฟอนต์ ให้ตรวจว่าเครื่องต่ออินเทอร์เน็ตได้ เพราะ `google_fonts` โหลด Noto Sans Thai ตอนรันครั้งแรก

## โครงสร้างไฟล์

```
lib/
├── main.dart                  จุดเริ่มต้นแอป
├── theme/app_theme.dart       สี ระยะห่าง มุมโค้ง ฟอนต์ (ตรงกับหน้า Design System)
├── data/mock_data.dart        โมเดล + ข้อมูลตัวอย่าง (ไว้แทนที่ด้วย Supabase)
├── widgets/common.dart        ปุ่ม ชิป ช่องกรอก การ์ด ดาวรีวิว
└── screens/
    ├── login_screen.dart              01 เข้าสู่ระบบ
    ├── register_screen.dart           02 สมัครสมาชิก
    ├── main_shell.dart                แถบเมนูล่าง 5 แท็บ
    ├── home_screen.dart               03 หน้าแรก
    ├── communities_screen.dart        04 ชุมชนทั้งหมด
    ├── community_detail_screen.dart   05 รายละเอียดชุมชน
    ├── booking_screen.dart            จองกิจกรรม (ดรอปดาวน์เลือกวัน + รอบเวลา)
    ├── reviews_screen.dart            รีวิวความพึงพอใจ
    ├── trip_plans_screen.dart         06 แผนทริปของฉัน
    ├── trip_detail_screen.dart        07 รายละเอียดแผน
    ├── chat_list_screen.dart          08 แชท
    ├── chat_room_screen.dart          09 ห้องแชท realtime
    └── profile_screen.dart            10 โปรไฟล์
```

## ต่อ Supabase

ตอนนี้ทุกหน้าอ่านข้อมูลจาก `lib/data/mock_data.dart` เมื่อพร้อมต่อฐานข้อมูลจริง
ให้เพิ่ม `supabase_flutter` ใน pubspec แล้วสร้าง service ที่คืนค่าเป็นโมเดลชุดเดิม
(`Community`, `Activity`, `TripPlan`, `Review`, `ChatMessage`) หน้าจอจะไม่ต้องแก้เลย

ตารางที่แนะนำ: `communities`, `activities`, `bookings` (มี `booking_date`, `time_slot`, `people`),
`trip_plans`, `trip_items`, `reviews`, `messages`
