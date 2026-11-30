# Quickstart: R02-G25-10

```bash
python3 scripts/check_device_rows.py --experience r02-g25.starlight-surveyors
```

```bash
python3 scripts/release_check.py --only device-rows-r02-g24 device-rows-r02-g25
```

```bash
python3 scripts/test_scripts.py
```

Expected: the check prints `device-rows r02-g25.starlight-surveyors: PASS (9 rows, 12 scenarios)`; every command exits
0. No command contacts a device. Run after R02-G25-09 is recorded and the definition exists.
