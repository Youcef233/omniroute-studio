# OmniRoute Studio

مساحة عمل وواجهة دردشة ذكاء اصطناعي (RTL) مرتبطة بخدمة **OmniRoute**، تجمع بين واجهة ويب في ملف واحد (`omniroute_studio.html`)، وخادم خلفي بلغة Python (`server.py` / `main.py`)، وتطبيق عميل بلغة Flutter.

## بنية المشروع

* `omniroute_studio.html` — واجهة الويب التفاعلية ولوحة إدارة الأفكار والمشاريع.
* `main.py` — نقطة الدخول لتشغيل الخادم المحلي (`server.py`).
* `server.py` — الخادم الخلفي والربط مع واجهة البث والاستوديو.
* `main.dart` — نقطة دخول تطبيق Flutter.
* `chat_screen.dart` — شاشة المحادثة.
* `chat_message.dart` — نموذج رسائل الدردشة.
* `omniroute_stream_service.dart` — خدمة استقبال البث من OmniRoute.
* `pubspec.yaml` — تعريف حزم واعتماديات Flutter.

## التشغيل المحلي في Termux

### أ) تشغيل الخادم والواجهة
```bash
python main.py

