# مسبحتي — Al-Masbah Pro

Free, open-source Islamic azkar & tasbeeh app for Android (Flutter), by [AI4EduTech](https://ai4edutech.com).

## Features
- 145 authentic azkar and duas in 15 categories (morning, evening, after prayer, sleep, Quranic & prophetic duas, salawat, istighfar…), each with its virtue (ayah / hadith) and source
- Tap any zikr in the library to count it instantly, or send it to the tasbeeh orb
- Offline prayer times (Egyptian General Authority, Umm al-Qura, MWL) with live countdown and alerts
- "صلِّ على محمد ﷺ" voice reminders on a schedule you choose
- Morning / evening / sleep / after-prayer reminders
- Home-screen widgets: prayer times, one-tap tasbeeh orb, rotating ayah/hadith
- 7 UI languages, 4 themes, works fully offline

## Build
```
flutter pub get
flutter build apk --release
```
Release signing uses `android/key.properties` (not in the repo). Without it, build with the debug key.

## Credits
- Salawat voice clips: [ShafeeZekr](https://github.com/islamalorabi/ShafeeZekr) by Islam AlorabI (MIT)
- Amiri font (SIL Open Font License)

## License
MIT — see [LICENSE](LICENSE).
