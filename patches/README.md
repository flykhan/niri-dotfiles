# patches/

`inir update` 会覆盖 `~/.local/share/inir/files/current/share/inir-files/i18n/`，
所以 iNiR Files 的中文翻译放在这里，升级后跑一次：

```bash
./patches/apply-inir-files-zh.sh
```

- `inir-files-zh_CN.json` —— 626 条，对应上游 `es_419.json` 的全部键（0 缺失 / 0 多余），`%1..%n` 占位保留。
