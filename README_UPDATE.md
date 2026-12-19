# OmniRoute App - Fix for main.py

هذا الملف يحتوي على النسخة المحدّثة من `main.py` لحل خطأ:
`RuntimeError: لم يتم العثور على دالة main() أو كائن app داخل server.py.`

## ماذا تغيّر؟
- يبحث `main.py` أولاً عن `server.main()` ثم `server.app`.
- إذا لم يجدهما، يكتشف تلقائياً أي كلاس يرث من `BaseHTTPRequestHandler` داخل `server.py` (مهما كان اسمه) ويشغّله باستخدام `ThreadingHTTPServer`.
- لم يتم تضمين `server.py` حتى لا يُستبدل الكود الخاص بك في المستودع.

## طريقة الرفع على GitHub
1. فك الضغط عن ملف `omniroute-app-fix.zip`.
2. افتح المستودع على GitHub ثم اختر **Add file > Upload files**.
3. ارفع ملف `main.py` ليتم استبدال النسخة القديمة، ثم اضغط **Commit changes**.
4. في Termux داخل مجلد المشروع نفّذ:
   ```bash
   git pull
   python main.py
   ```
