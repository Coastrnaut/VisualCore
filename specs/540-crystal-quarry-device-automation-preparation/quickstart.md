# Quickstart: R02-G24-10

```bash
python3 scripts/check_device_rows.py --experience r02-g24.crystal-quarry
```

```bash
python3 scripts/release_check.py --only device-rows-r02-g23 device-rows-r02-g24
```

```bash
python3 scripts/test_scripts.py
```

Expected: the check prints `device-rows r02-g24.crystal-quarry: PASS (8 rows, 12 scenarios)`; every command exits 0.
No command contacts a device. Run after R02-G24-09 is recorded and the definition exists.
