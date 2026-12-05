<div align="center">
  <img src="assets/logo.svg" alt="Логотип Inscrap" width="128" />
  <h1>Inscrap</h1>
  <p>Выгрузка каталога любого магазина на <a href="https://www.insales.ru/">InSales</a> в JSON, CSV, XLSX или TXT одной командой.</p>

  <p>
    <a href="https://github.com/exec-cmd/insales-scraper/actions/workflows/ci.yml"><img src="https://github.com/exec-cmd/insales-scraper/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
    <a href="https://www.python.org/"><img src="https://img.shields.io/badge/python-3.13%2B-3776AB?logo=python&logoColor=white" alt="Python 3.13+" /></a>
    <a href="https://github.com/exec-cmd/insales-scraper/releases"><img src="https://img.shields.io/github/v/release/exec-cmd/insales-scraper" alt="Release" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/лицензия-MIT-lightgrey" alt="Лицензия: MIT" /></a>
  </p>

  <p>
    <a href="README.md">English</a> · <strong>Русский</strong>
    &nbsp;|&nbsp;
    <a href="#установка">Установка</a> · <a href="#использование">Использование</a> · <a href="https://github.com/exec-cmd/insales-scraper/releases">Релизы</a>
  </p>
</div>

## О программе

Inscrap берёт ссылки на товары из `sitemap.xml` магазина на InSales, запрашивает каждый товар через его JSON-эндпоинт и сохраняет названия, описания, цены, остатки, изображения и варианты в файл.

- **Несколько форматов выгрузки.** Сохранение в `.json`, `.csv`, `.xlsx` или `.txt` — формат выбирается по расширению файла.
- **Параллельная загрузка и повторы.** Настраиваемое число одновременных запросов (`-c`), повторов (`-r`), поддержка прокси (`-p`) и режима остановки при первой ошибке (`-f`).
- **Сменные HTTP-транспорты.** Выбор между `httpx` (по умолчанию) и `curl_cffi` через `-t`.
- **Расписание и автозапуск.** Повторные запуски с заданным интервалом (`--count` / `--interval`) или установка пользовательского сервиса systemd в Linux (`inscrap install-service`).

## Скриншоты

<p align="center">
  <img src="assets/screenshots/scrape.png" alt="Процесс выгрузки и итоговая статистика Inscrap" width="820" />
</p>

<p align="center">
  <img src="assets/screenshots/cli.png" alt="Параметры CLI и HTTP-транспорты Inscrap" width="820" />
</p>

## Установка

### Linux / macOS

```sh
curl -fsSL https://raw.githubusercontent.com/exec-cmd/insales-scraper/main/install.sh | sh
```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/exec-cmd/insales-scraper/main/install.ps1 | iex
```

Установщик проверяет наличие [uv](https://docs.astral.sh/uv/) (при отсутствии предложит установить его) и ставит последний wheel из GitHub Releases как изолированный инструмент `uv`.

### Другие способы

Требуются Python 3.13+ и [uv](https://docs.astral.sh/uv/).

- **Из wheel-файла в GitHub Releases:** скачайте `insales_scraper-<версия>-py3-none-any.whl` со страницы [Релизов](https://github.com/exec-cmd/insales-scraper/releases) и выполните:
  ```sh
  uv tool install ./insales_scraper-<версия>-py3-none-any.whl
  ```
- **Из клонированного репозитория (глобальный инструмент):**
  ```sh
  uv tool install .
  inscrap run --help
  ```
- **Локальная сборка wheel:**
  ```sh
  uv build
  uv tool install dist/insales_scraper-1.3.0-py3-none-any.whl
  ```
- **Запуск без установки (из клонированного репозитория):**
  ```sh
  uv run inscrap run https://shop.example.com -o products.xlsx
  ```
- **Удаление:**
  ```sh
  uv tool uninstall insales-scraper
  ```

## Использование

```sh
inscrap run URL [OPTIONS]
inscrap transport                        # список доступных HTTP-транспортов
inscrap install-service URL [OPTIONS]    # запуск как сервис systemd (Linux)
inscrap uninstall                        # удалить этот сервис
```

Можно передать как адрес магазина, так и прямую ссылку на `sitemap.xml`. Формат результата определяется расширением файла (без `-o` результат сохраняется в `output.json`):

```sh
inscrap run https://shop.example.com -o products.json
inscrap run https://shop.example.com -o products.csv
inscrap run https://shop.example.com -o products.xlsx
inscrap run https://shop.example.com -o products.txt
inscrap run https://shop.example.com/sitemap.xml
```

> [!NOTE]
> Каталог для выходного файла должен существовать заранее (`mkdir -p data`).

### Параметры

`run` и `install-service` принимают одни и те же параметры:

| Параметр | Что делает | По умолчанию |
| --- | --- | --- |
| `-o`, `--output` | Путь к результату. Формат задаётся расширением `.json`, `.csv`, `.xlsx` или `.txt`. | `output.json` |
| `-c`, `--concurrency` | Одновременных запросов товаров, 1–50. | `5` |
| `-r`, `--retries` | Максимум попыток запроса на один адрес, включая первую, 1–50. | `5` |
| `-t`, `--transport` | HTTP-клиент: `httpx` или `curl_cffi`. Список — `inscrap transport`. | `httpx` |
| `-f`, `--fail-fast` | Прервать всю выгрузку после первой ошибки запроса товара. | выкл. |
| `-p`, `--proxy` | URL прокси-сервера для HTTP-запросов. | не задан |
| `--interval` | Пауза между запусками в секундах, минимум 1. | `15` |
| `--count` | Количество запусков, минимум 1. | `1` |

Для большого каталога повышайте параллелизм постепенно, чтобы не перегружать магазин:

```sh
inscrap run https://shop.example.com -c 10 -r 3 -o catalog.csv
```

### Расписание и автозапуск

`--count` выполняет выгрузку несколько раз подряд с паузой `--interval` секунд. **Каждый запуск перезаписывает выходной файл**, поэтому в нём всегда последний снимок:

```sh
inscrap run https://shop.example.com -o data/catalog.json --count 24 --interval 3600
```

В Linux с systemd `install-service` записывает пользовательский юнит в `~/.config/systemd/user/inscrap.service`, включает и сразу запускает его (команда `inscrap` должна быть в `PATH`):

```sh
inscrap install-service https://shop.example.com -o data/catalog.csv --count 24 --interval 3600
inscrap uninstall
```

Юнит перезапускается при сбое. Обе команды вызывают `systemctl --user`.

### Что попадёт в выгрузку

Для каждого товара сохраняются идентификатор, название, описание, ссылка, наличие, изображения и варианты. У варианта — свои идентификатор, название, SKU, штрихкод, наличие, остаток, цена и старая цена.

| Формат | Структура |
| --- | --- |
| JSON | Полная вложенная структура: товары с вариантами. |
| CSV / XLSX | Одна строка на вариант; поля товара повторяются в каждой строке. Изображения объединены через `; `. |
| TXT | Текстовое представление каждого товара. |

### Как это работает

1. Открывает переданный `sitemap.xml` (для адреса магазина добавляет `/sitemap.xml`).
2. Оставляет ссылки, содержащие `/product/`.
3. Запрашивает JSON каждого товара, добавляя `.json` к его URL.
4. Сохраняет загруженные товары. Товары с ошибками по умолчанию пропускаются и учитываются в итоговой статистике; с `--fail-fast` выгрузка прерывается.
