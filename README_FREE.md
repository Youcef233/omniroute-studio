# تشغيل OmniRoute Studio بالمجان (Groq أو Gemini)

هذا الملف يحدّث `server.py` ليربط **OmniRoute Studio** مباشرة بمزوّد مجاني (افتراضياً **Groq** أو **Gemini**) مع تعطيل عرض قائمة الملفات (Directory listing).

## خطوات الرفع في GitHub
1. فك الضغط عن `omniroute-free-server.zip`.
2. ارفع `server.py` إلى جذر المستودع على GitHub واستبدل النسخة القديمة.

## التشغيل في Termux
### 1) عبر Groq (مجاني وسريع)
```bash
cd ~/projects/omniroute-app
git pull --ff-only
export OMNIROUTE_PROVIDER="groq"
export OMNIROUTE_API_KEY="ضع_مفتاح_Groq_هنا"
python main.py
```

### 2) عبر Gemini (Google AI Studio المجاني)
```bash
export OMNIROUTE_PROVIDER="gemini"
export OMNIROUTE_API_KEY="ضع_مفتاح_Gemini_هنا"
export OMNIROUTE_MODEL="gemini-2.5-flash"
python main.py
```

## التحقق
افتح في المتصفح:
`http://127.0.0.1:8000/omniroute_studio.html`
