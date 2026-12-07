# ZStdStatic – статическая линковка Zstandard для Delphi / Free Pascal (Win64)

## Что внутри

- `ZStdStatic.pas` – unit с полным набором стабильных API ZSTD (аналог динамического `ZSTDLib.pas`).
- Оставлены только `*.o`, на которые есть ссылки из объявленного API (сжатие, распаковка, streaming, словари для compress/decompress). Словарный *тренинг* (`ZDICT_*`, cover/divsufsort) и многопоточность (`ZSTDMT`/`POOL`) в этом `libzstd_static.lib` не вызываются из ядра — объекты выкинуты. `ZSTD_c_nbWorkers` в этой сборке не работает: статическая библиотека собрана без `ZSTD_MULTITHREAD`.

## Как использовать

1. Добавьте папку `ZStdStatic` в проект (или скопируйте `ZStdStatic.pas` + все `.o` рядом с ним).
2. В uses укажите `ZStdStatic`.
3. Собирайте **только под Win64**.
4. Пути в директивах `{$L xxx.o}` относительные – файлы должны лежать в той же папке, что и unit (или поправьте пути).

Пример:

```pascal
uses
  ZStdStatic;

var
  Src, Dst: TBytes;
  Bound, Compressed: size_t;
begin
  Src := BytesOf('Hello ZSTD static!');
  Bound := ZSTD_compressBound(Length(Src));
  SetLength(Dst, Bound);
  Compressed := ZSTDCheck('ZSTD_compress',
    ZSTD_compress(@Dst[0], Bound, @Src[0], Length(Src), 3));
  SetLength(Dst, Compressed);
  // ...
end;
```

## Важные замечания

- `memset` / `memcpy` / `memmove` / `malloc` / `free` / `calloc` / `___chkstk_ms` реализованы в самом unit. dcc64 выкидывает `.o`, если на него нет прямой ссылки из Pascal — в `initialization` берётся адрес одного символа из каждого объекта.
- Могут потребоваться символы CRT (`memcpy`, `malloc`, `free`, `memcmp`…). Delphi обычно их резолвит. Если появятся unresolved externals – добавьте в линковку соответствующую CRT или реализуйте тонкие обёртки.
- Многопоточность в этот набор **не** входит. `nbWorkers` требует пересборки zstd с `-DZSTD_MULTITHREAD` и объектов `zstdmt_compress.o` / `pool.o`.
- Experimental API (то, что требует `#define ZSTD_STATIC_LINKING_ONLY` в C) в этот unit **не** вынесен.
- Для 32-bit / других компиляторов (MinGW, Clang) эти `.o` не подходят – нужна пересборка библиотеки.

## Альтернативы

Если статические MSVC-объекты вызывают проблемы с CRT, можно:

- Использовать готовый проект [YWtheGod/ZSTD4Delphi](https://github.com/YWtheGod/ZSTD4Delphi) (у них уже скомбинированные `.o` под Delphi).
- Для Free Pascal / Lazarus на Windows часто проще взять MinGW-версию `libzstd.a` и линковать через `{$linklib}`.

## Лицензия

Zstandard – dual license BSD / GPLv2 (как в оригинальной библиотеке).  
Этот unit – обёртка, распространяется на тех же условиях.
