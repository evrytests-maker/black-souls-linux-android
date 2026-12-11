# BLACK SOULS Android — локальная тестовая сборка

Этот каталог содержит полный исходник специализированного `mkxp-z` Android
порта для BLACK SOULS I и II. **APK не публикуется до проверки на устройстве.**
Оригинальная документация базового движка сохранена в `UPSTREAM_README.md`.

## Что изменено относительно upstream

- автономный `assets/bundle`: игра и RTP распаковываются один раз в приватное
  хранилище приложения;
- автоматический запуск нужной части без общего лаунчера;
- поддержка `postloadScript` в `Config` и `mriRgssMain`;
- общие `controls_layer.rb` и `save_dir.rb` из `../shared`;
- специальная тач-раскладка: D-pad, OK, BACK, RUN, Q/R, F/G/C, FAST и мышь;
- разные `applicationId`, иконки и каталоги сохранений для двух частей;
- отдельный BS2 patch overlay для исправленного OGV;
- удалены разрешения на сеть, доступ ко всем файлам, обои и вибрацию;
- `arm64-v8a`, Android 5.0+ (API 21), target API 37, 16 KB alignment;
- Dockerfile повторяет прерванное скачивание host Ruby вместо потери прогресса.

## Подготовка и сборка BS1

```bash
cd android
python3 tools/prepare_game.py --number 1 \
  --game "/path/to/Black Souls I" \
  --rtp "/path/to/mkxp-z/RTP/RPGVXAce" \
  --icon "/path/to/black-souls-1.png"
bash build.sh arm64-v8a
```

## Подготовка и сборка BS2 + DLC

```bash
python3 tools/prepare_game.py --number 2 \
  --game "/path/to/Black Souls II + 3 DLC" \
  --rtp "/path/to/mkxp-z/RTP/RPGVXAce" \
  --patch "/path/to/mkxp-z/patches/Black Souls II" \
  --icon "/path/to/black-souls-2.png"
bash build.sh arm64-v8a
```

`prepare_game.py` создаёт:

- `app/src/main/assets/bundle/game` — Data/Graphics/Audio/Movies и Ruby-слои;
- `app/src/main/assets/bundle/rtp` — RPG Maker VX Ace RTP;
- `game.properties` — номер, package id и название выбранной части;
- `build/bsN-input-manifest.sha256` — хеши всех входных файлов;
- `bundle/version` и `bundle/size` — контроль обновления распакованной копии.

Игровые assets исключены через `.gitignore`. Не добавляйте их в Git.

Результат находится в `dist/` и называется примерно так:

```text
BLACK-SOULS-I-Android-0.1.0-arm64-v8a-release.apk
BLACK-SOULS-II-Android-0.1.0-arm64-v8a-release.apk
```

## Установка на тестовое устройство

```bash
adb install -r "dist/BLACK-SOULS-I-Android-0.1.0-arm64-v8a-release.apk"
```

Или скопируйте APK на телефон и откройте его, разрешив установку из выбранного
источника. Первая распаковка требует место примерно под APK плюс ещё столько же
под игровые файлы. Сохранения остаются при обновлении ресурсов.

Логи:

```bash
adb logcat --pid="$(adb shell pidof -s com.community.blacksouls1)"
# Для второй части:
adb logcat --pid="$(adb shell pidof -s com.community.blacksouls2)"
```

Если `pidof` недоступен, используйте `adb logcat` и ищите `mkxp-z`, `SDL`,
`AndroidRuntime`, `ruby` и `BLACK SOULS`.

## Подпись и публикация

Текущий `app/mkxpz-debug.jks` — публичный debug-ключ базового проекта. Он
подходит только для локального теста: любой может подписать обновление тем же
ключом. Для релиза необходимо создать отдельный приватный ключ, хранить его
вне Git, в GitHub Secrets добавить `KEYSTORE_BASE64`, `KEY_ALIAS`,
`KEY_PASSWORD`, `STORE_PASSWORD` и публиковать SHA-256 сертификата/APK.

Перед публикацией также необходимо:

1. проверить запуск и первую распаковку;
2. проверить D-pad, все кнопки, мышь и ввод имени;
3. проверить бой, сохранение/загрузку, видео и звук;
4. проверить свободное место и поведение при нехватке памяти;
5. убедиться в правах на распространение игровых ресурсов и RTP.

## Происхождение кода

База: `BookerRues9/mkxp-z-android-reworked`, commit
`88d16d3fbce67e74a0d219e2ab9e81588184b1a2`, который основан на
`thehatkid/mkxp-z-android` и `mkxp-z/mkxp-z`. Изменения находятся непосредственно
в этом каталоге и доступны для аудита.
