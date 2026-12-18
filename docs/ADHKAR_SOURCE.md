# مصدر نصوص الأذكار

## المصدر

- **الكتاب:** حصن المسلم من أذكار الكتاب والسنة — سعيد بن علي بن وهف القحطاني.
- **الملف المستخدم:** `hisn.json` من ريبو GitHub: https://github.com/asellam/HisnElMuslim
- **الـ commit:** `872764ca013116c905f7fc9c3dc972c27cd37d4a`
- **تاريخ السحب:** 18 ديسمبر 2026
- **الملف في التطبيق:** `assets/adhkar/adhkar.json`

الريبو بيقول في README إن الأذكار اتكتبت بخط اليد من الكتاب المطبوع (دار السجلات)، وبعدها
اتقارنت بنسخة محمّلة من الإنترنت واتصححت أخطاؤها بخوارزمية Levenshtein، واتحتفظ بالنسخة
المكتوبة المصححة.

## الترخيص

MIT License — Copyright (c) 2021 Abdellah SELLAM. النص الكامل:

```
MIT License

Copyright (c) 2021 Abdellah SELLAM

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## المجموعات وعدد الأذكار

| المجموعة | المعرّف | عدد الأذكار | الترتيب | الأبواب في المصدر |
| --- | --- | --- | --- | --- |
| أذكار الصباح | `morning` | 31 | رفيق | أذكار الصباح + أذكار المساء + أذكار النوم + دعاء الهم والحزن + الاستغفار |
| أذكار المساء | `evening` | 30 | رفيق | أذكار المساء + أذكار النوم + دعاء الهم والحزن + الاستغفار |
| أذكار النوم والاستيقاظ | `sleep` | 19 | حصن المسلم | أذكار النوم + أذكار الاستيقاظ من النوم |
| أذكار بعد الصلاة | `after_prayer` | 8 | حصن المسلم | الأذكار بعد السلام من الصلاة |
| أذكار الوضوء | `wudu` | 4 | حصن المسلم | الذكر قبل الوضوء + الذكر بعد الفراغ من الوضوء |
| **الإجمالي** | | **92** | | |

## ترتيب الصباح والمساء

ترتيب وعدد أذكار الصباح (31) والمساء (30) متطابقين مع تطبيق رفيق
(`github.com/Mahmoud-725/rafiq`، الملف `android/base/index.html.base`، مصفوفة `DATA`)،
بناءً على طلب محمود بنقل المحتوى بنفس الترتيب.

بعض أذكار رفيق مش موجودة في نسخة حصن المسلم المستخدمة، فاتاخدت بنص رفيق نفسه
واتعلّمت في الملف بحقل `"source": "rafiq"` بدل `"hisn"`. دي 3 نصوص فريدة
(6 خانات: 3 في الصباح و3 في المساء):

- «اللَّهُمَّ إِنَّا نَعُوذُ بِكَ مِنْ أَنْ نُشْرِكَ بِكَ شَيْئًا نَعْلَمُهُ...»
- «يَا رَبِّ لَكَ الْحَمْدُ كَمَا يَنْبَغِي لِجَلَالِ وَجْهِكَ...»
- «اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، عَلَيْكَ تَوَكَّلْتُ...»

محتاجة مصدر موثّق قبل الشحن النهائي.

### التكرار

أرقام التكرار لأذكار الصباح والمساء مأخوذة من رفيق (قرار محمود: «زي رفيق بالظبط»).
في 3 أذكار بتختلف عن حصن المسلم: «يا حي يا قيوم» 3 (حصن 1)، «اللهم إني أعوذ بك من الهم والحزن» 3 (حصن 1)،
«أستغفر الله وأتوب إليه» 10 (حصن 100). باقي الأقسام (نوم، بعد الصلاة، وضوء) تكرارها من حصن المسلم زي ما هي.

### حقل الفضل

`fadl` هو نص الفضل اللي كان في رفيق (الحقل `f`)، بيتعرض في صندوق منفصل تحت الذكر.
26 ذكر من 61 عندهم نص فضل.

## قواعد النقل

- النص والتكرار والمرجع منقولين بالحرف من الملف المصدر، بدون أي تعديل أو اختصار.
- `reference` هو نفس نص `Reference` في المصدر (رقم الحديث/الكتاب زي ما هو مكتوب عنده)، وهو **اختياري**: الذكور اللي جاية من رفيق مالهاش مرجع فبيتساب فاضي ومش بيتعرض في الشاشة.
- `chapter` هو اسم الباب في المصدر، عشان أي ذكر يتراجع بسهولة.
- مفيش ذكر مضاف من خارج المصدر، ومفيش صياغة من عندنا.

## ملاحظة عن azkar.me

اتفحص الموقع كخيار أول، بس شروط الخدمة (آخر تحديث 24 سبتمبر 2026) مش بتمنح ترخيص
لإعادة استخدام النصوص: بتمنع "استنساخ المحتوى بشكل ينتهك الحقوق"، وبنود الملكية الفكرية
بتتكلم عن الواجهة والتصميم والكود. وكمان الموقع مفيهوش قسم لأذكار الوضوء. فاتمش النقل منه،
واتم الاعتماد على ملف MIT من نفس الكتاب اللي الموقع بيذكره كمصدر.
