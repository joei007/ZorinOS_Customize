# No Input Source Popup

GNOME Shell extension ที่ปิด popup ตอนสลับ keyboard layout
ทำให้สลับภาษา (เช่น ไทย/อังกฤษ) ด้วยปุ่มเดียวได้ต่อเนื่อง ไม่มีกล่องรายชื่อ layout เด้งขึ้นมา

## ปัญหาที่แก้

เมื่อตั้งปุ่มสลับ layout เป็นปุ่มเดี่ยว เช่น grave accent (`` ` ``)
GNOME Shell จะแสดง popup รายชื่อ input source ทุกครั้งที่กดปุ่ม
extension นี้เปลี่ยนตัวจัดการปุ่มสลับให้สลับ layout ตรงๆ โดยไม่เรียก popup

## ความต้องการของระบบ

| รายการ | เวอร์ชัน |
| --- | --- |
| GNOME Shell | 45 ขึ้นไป (ใช้ ES modules) |
| ทดสอบแนวคิดสำหรับ | Zorin OS 18 (GNOME 46) |

สำหรับ GNOME 43-44 (เช่น Zorin OS 17) ต้องใช้โค้ดแบบ legacy `imports`
ซึ่งไม่ได้รวมอยู่ในชุดนี้

## การติดตั้ง

```bash
chmod +x install-no-input-popup.sh
./install-no-input-popup.sh
```

จากนั้น **log out แล้ว log in ใหม่** (Wayland ไม่รองรับการรีสตาร์ท Shell ด้วย `Alt+F2`, `r`)

สคริปต์จะ:

1. ตรวจว่า GNOME Shell เป็นเวอร์ชัน 45 ขึ้นไป
2. สร้างไฟล์ `metadata.json` และ `extension.js` ใน
   `~/.local/share/gnome-shell/extensions/no-input-popup@joei/`
3. เพิ่ม extension ลงรายการที่เปิดใช้งาน (`org.gnome.shell enabled-extensions`)

## การตั้งปุ่มสลับ layout

extension อ่านปุ่มลัดจากค่าเดิมของระบบ จึงไม่ต้องตั้งปุ่มใหม่
ตัวอย่างการตั้งปุ่ม grave accent:

```bash
gsettings set org.gnome.desktop.wm.keybindings switch-input-source "['grave']"
```

ตรวจค่าปัจจุบัน:

```bash
gsettings get org.gnome.desktop.wm.keybindings switch-input-source
gsettings get org.gnome.desktop.input-sources sources
```

## การถอนการติดตั้ง

```bash
./install-no-input-popup.sh uninstall
```

แล้ว log out และ log in ใหม่

## แก้ปัญหา

ดู error ของ GNOME Shell ขณะกดปุ่มสลับ layout:

```bash
journalctl -f -o cat /usr/bin/gnome-shell
```

ตรวจสถานะ extension:

```bash
gnome-extensions info no-input-popup@joei
```

## ข้อจำกัด

- ใช้ตัวแปร private ของ GNOME Shell (`_inputSources`, `_currentSource`, `_keybindingAction`)
  อาจใช้ไม่ได้หลังอัปเดต GNOME เป็นเวอร์ชันใหม่
- ถ้ามี layout มากกว่า 2 ตัว การสลับจะวนตามลำดับในรายการ ไม่ใช่ตามลำดับที่ใช้ล่าสุด
- เมื่อปิด extension ระบบจะกลับไปใช้ popup ตามเดิม
