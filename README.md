# OmniRoute Workspace & Flutter Client

حزمة متكاملة لتطبيق دردشة ذكاء اصطناعي ولوحة أفكار مشتركة مرتبطة بـ **OmniRoute**، تضم:
- **مساحة العمل (`web/omniroute_studio.html`):** واجهة ويب عربية (`RTL`) مع وضع محاكاة (**Demo Mode**)، بث حي (**SSE Streaming**)، ولوحة أفكار قابلة للتصدير (`Markdown` و `JSON`).
- **خادم محلي وبروكسي CORS (`web/server.py`):** لتشغيل الواجهة محلياً وتمرير الطلبات إلى خادم **OmniRoute** دون مشاكل `CORS`.
- **تطبيق موبايل (`flutter_app/`):** هيكل مشروع **Flutter** يدعم التدفق الحي وإعدادات الاتصال المحفوظة.

## التشغيل السريع (الويب + بروكسي CORS)
```bash
cd web
OMNIROUTE_BASE_URL=http://127.0.0.1:4000/v1 python3 server.py
```
ثم افتح `http://127.0.0.1:8080/omniroute_studio.html` في المتصفح.

## رفع المشروع على GitHub
```bash
git init
git add .
git commit -m "Initial commit: OmniRoute Studio & Flutter client"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/omniroute-studio.git
git push -u origin main
```
