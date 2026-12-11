# BLACK SOULS — Linux / Android community build

Неофициальный набор для запуска локальной копии **BLACK SOULS I** и
**BLACK SOULS II + 3 DLC** через [mkxp-z](https://github.com/mkxp-z/mkxp-z).
В репозитории находятся исходники порта, PC-прослойка управления и полные
команды сборки. Игровых ресурсов и RPG Maker RTP в Git нет.

## Что собирается

| Пакет | Содержимое | Статус |
|---|---|---|
| `Black-Souls-I-Complete-…AppImage` | Первая часть, RTP, движок, прослойка | Проверен стартовый экран |
| `Black-Souls-II-Complete-…AppImage` | Вторая часть + 3 DLC, видеопатч, RTP | Проверен стартовый экран |
| `BLACK-SOULS-I-Android-…apk` | Первая часть для `arm64-v8a` | Ожидает тест на Android |
| `BLACK-SOULS-II-Android-…apk` | Вторая часть + DLC для `arm64-v8a` | Ожидает тест на Android |
| `Black-Souls-Community-…AppImage` | Маленький installer без игры, собранный в GitHub Actions | Публичная проверочная CI-сборка |

**Одна игра — один файл.** APK на устройство не устанавливались и не
публикуются до подтверждения отдельного теста.

## Структура

- `linux/` — AppRun, launcher, установщик и сборка AppImage;
- `shared/controls_layer.rb` — клавиатура EN/RU, мышь, 8 направлений,
  клики по врагам, карта с автопоиском пути, ввод текста и чисел;
- `shared/save_dir.rb` — сохранения вне read-only AppImage;
- `android/` — полный Android-проект и тач-раскладка;
- `payload/` — локальные игра/RTP, исключённые из Git;
- `versions.env` — точные версии и хеши внешних инструментов;
- `.github/workflows/linux-appimage.yml` — публичная сборка installer из
  исходников `mkxp-z`, без загрузки APK или полных игровых ресурсов.

## Требуемая структура локальных файлов

```text
payload/
  Black Souls I/
    Game.ini
    Data/Scripts.rvdata2
    Audio/
    Graphics/
  Black Souls II + 3 DLC/
    Game.ini
    Data/Scripts.rvdata2
    Audio/
    Graphics/
    Movies/
  mkxp-z/
    RTP/RPGVXAce/
    patches/Black Souls II/       # если используется локальный видеопатч
```

Вместо копирования можно создать симлинки. В Git попадает только
`payload/README.md`.

## Полные AppImage — по одному на игру

Нужны локальный `mkxp-z.x86_64` и его `stdlib`. В этом проекте закреплён
`mkxp-z 2.4.2`, коммит `a8f9d9ee331034b7778d0f6c3a5603de8b87388f`.

```bash
# Первый AppImage
make appimage GAME=1 INCLUDE_GAME=1 \
  PAYLOAD_ROOT="/path/to/Black Souls" \
  MKXP_Z_BINARY="/path/to/mkxp-z/mkxp-z.x86_64" \
  MKXP_Z_STDLIB="/path/to/mkxp-z/stdlib" \
  MKXP_Z_SCRIPTS="/path/to/mkxp-z/scripts"

# Второй AppImage
make appimage GAME=2 INCLUDE_GAME=1 \
  PAYLOAD_ROOT="/path/to/Black Souls" \
  MKXP_Z_BINARY="/path/to/mkxp-z/mkxp-z.x86_64" \
  MKXP_Z_STDLIB="/path/to/mkxp-z/stdlib" \
  MKXP_Z_SCRIPTS="/path/to/mkxp-z/scripts"

# Или оба последовательно (не использовать make -j)
make appimages
```

Файлы появятся в `dist/`. Запуск:

```bash
chmod +x dist/*.AppImage
./dist/Black-Souls-I-Complete-0.1.0-x86_64.AppImage run 1
./dist/Black-Souls-II-Complete-0.1.0-x86_64.AppImage run 2
```

Если AppImage не монтируется через FUSE, используйте:

```bash
APPIMAGE_EXTRACT_AND_RUN=1 ./dist/Black-Souls-I-Complete-0.1.0-x86_64.AppImage run 1
```

На слабом диске `APPIMAGE_EXTRACT_AND_RUN=1` будет медленнее, поскольку
содержимое сначала распаковывается во временную папку.

### Установка ярлыков

```bash
./dist/Black-Souls-I-Complete-0.1.0-x86_64.AppImage install
./dist/Black-Souls-II-Complete-0.1.0-x86_64.AppImage install
```

Для частей создаются разные файлы в `~/.local/share/black-souls/`, отдельные
ярлыки и команды `black-souls-1`, `black-souls-2`. Root и Wine не нужны.

### Маленький installer без игровых ресурсов

```bash
make appimage INCLUDE_GAME=0 \
  MKXP_Z_BINARY="/path/to/mkxp-z.x86_64" \
  MKXP_Z_STDLIB="/path/to/stdlib"
./dist/Black-Souls-Community-0.1.0-x86_64.AppImage install "/path/to/Black Souls"
```

Этот режим создаёт runtime с симлинками и не меняет исходную папку игры.

## Сохранения

```text
~/.local/share/black-souls-1/saves
~/.local/share/black-souls-2/saves
```

Они не входят в AppImage/APK, не удаляются при обновлении ресурсов и не
удаляются обычной командой `uninstall`. Удаление с `--purge` стирает их явно.

## Управление на ПК

- WASD / стрелки: движение в 8 направлениях и выбор;
- E / Space / Enter / Z: действие;
- Esc / Tab / Backspace / X / ПКМ: отмена, меню;
- Shift: бег и ускорение боя;
- Q / R, PageUp / PageDown: переключение героя;
- F / C: дополнительные игровые кнопки;
- Ctrl или СКМ: быстрая промотка;
- ЛКМ: меню, диалоги, бой, карта и автопоиск пути;
- колесо: списки и числа;
- F3: пауза и подсказка;
- F1: настройки движка;
- Alt+Enter: полноэкранный режим.

Русская и английская раскладки поддерживаются одновременно.

## Android — локальная сборка двух APK

Требуется Docker. Ресурсы в `android/app/src/main/assets/bundle/` не
коммитятся. Первая часть:

```bash
cd android
python3 tools/prepare_game.py --number 1 \
  --game "/path/to/Black Souls I" \
  --rtp "/path/to/mkxp-z/RTP/RPGVXAce" \
  --icon "/path/to/black-souls-1.png"
bash build.sh arm64-v8a
```

Вторая часть (с наложением видеопатча):

```bash
python3 tools/prepare_game.py --number 2 \
  --game "/path/to/Black Souls II + 3 DLC" \
  --rtp "/path/to/mkxp-z/RTP/RPGVXAce" \
  --patch "/path/to/mkxp-z/patches/Black Souls II" \
  --icon "/path/to/black-souls-2.png"
bash build.sh arm64-v8a
```

Готовый APK появится в `android/dist/`. Для новой части подготовка заменяет
`bundle/` и `game.properties`; перед каждой сборкой проверяйте выбранную часть.
Подробности — в `android/README.md`.

**Текущий APK предназначен для теста.** Он подписан стандартным публичным
debug-ключом upstream. Перед публичным распространением нужен отдельный
приватный release-ключ и проверка на устройстве.

## Проверка чистоты и повторяемость

- Точный исходный коммит движка указан в `versions.env` и `dist/BUILD_INFO`.
- `appimagetool` и type2 runtime скачиваются по стабильным ID и проверяются
  по SHA-256.
- Полный AppImage сопровождается `.payload.sha256` со списком хешей всех
  упакованных игровых файлов.
- GitHub Actions собирает installer из исходников и прикладывает исходный
  архив `mkxp-z`, `SOURCE_MANIFEST.txt`, `BUILD_INFO` и `SHA256SUMS`.
- `tools/check-repository.sh` запрещает игровые Data, APK, keystore и
  сгенерированные bundle в Git.
- Launcher не содержит сетевого кода. Специализированный Android-манифест не
  запрашивает сеть, обои, вибрацию или доступ ко «всем файлам».

Локальная проверка:

```bash
make check
APPIMAGE_EXTRACT_AND_RUN=1 ./dist/Black-Souls-I-Complete-0.1.0-x86_64.AppImage doctor
```

GitHub сам по себе не доказывает отсутствие вредоносного кода. Проверяйте
workflow, commit, хеши и сравнивайте локальную сборку с CI.

## Лицензии и игровые ресурсы

Код порта распространяется по GPL-3.0-or-later; уведомления находятся в
`LICENSE`, `linux/MKXP-Z-LICENSE.txt` и `THIRD_PARTY_NOTICES.md`.
BLACK SOULS и RPG Maker RTP не включены в Git. Публикация полных пакетов с
ними допустима только при наличии соответствующих прав на распространение.

Это неофициальный community-проект, а не релиз автора BLACK SOULS.
